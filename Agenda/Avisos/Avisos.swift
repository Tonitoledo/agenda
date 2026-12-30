import Foundation
import UIKit
import UserNotifications
import SwiftData
import BackgroundTasks
import AgendaCore

/// Avisos locales: los programa el propio iPhone, funcionan sin internet.
enum Avisos {
    static let idRefresco = "com.tonitoledo.agenda.refresco"
    static let categoria = "TAREA"
    static let accionHecha = "HECHA"
    static let accionPosponer = "POSPONER"
    static let prefijoPospuesto = "pospuesto|"

    static func registrarCategorias() {
        let hecha = UNNotificationAction(identifier: accionHecha, title: "Hecha ✓", options: [])
        let posponer = UNNotificationAction(identifier: accionPosponer, title: "Recordar en 10 min", options: [])
        let cat = UNNotificationCategory(identifier: categoria, actions: [hecha, posponer], intentIdentifiers: [], options: [])
        UNUserNotificationCenter.current().setNotificationCategories([cat])
    }

    static func pedirPermiso() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    static func permitidos() async -> Bool {
        let ajustes = await UNUserNotificationCenter.current().notificationSettings()
        switch ajustes.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        default: return false
        }
    }

    /// Borra los avisos programados y los vuelve a crear a partir de las tareas guardadas.
    @MainActor
    static func reprogramar() async {
        let contexto = Almacen.contenedor.mainContext
        let tareas = (try? contexto.fetch(FetchDescriptor<Tarea>())) ?? []
        var porID: [String: Tarea] = [:]
        for t in tareas { porID[t.uid.uuidString] = t }
        let datos = tareas.map {
            TareaParaAvisos(id: $0.uid.uuidString, regla: $0.regla, completada: $0.completada,
                            diasCompletados: Set($0.diasCompletados))
        }
        let plan = Almacen.fechas.planAvisos(datos, ahora: Date())

        let centro = UNUserNotificationCenter.current()
        let pendientes = await centro.pendingNotificationRequests()
        let quitar = pendientes.map(\.identifier).filter { !$0.hasPrefix(prefijoPospuesto) }
        centro.removePendingNotificationRequests(withIdentifiers: quitar)

        for a in plan {
            guard let t = porID[a.tareaID] else { continue }
            let contenido = UNMutableNotificationContent()
            contenido.title = t.titulo.isEmpty ? "Tarea" : t.titulo
            contenido.body = texto(de: t)
            contenido.sound = .default
            contenido.categoryIdentifier = categoria
            var info: [String: String] = ["tarea": a.tareaID]
            if let dia = a.dia { info["dia"] = dia }
            contenido.userInfo = info

            let disparador: UNCalendarNotificationTrigger
            switch a.cuando {
            case .unaVez(let fecha):
                let c = Almacen.fechas.calendario.dateComponents([.year, .month, .day, .hour, .minute], from: fecha)
                disparador = UNCalendarNotificationTrigger(dateMatching: c, repeats: false)
            case .repetido(let c):
                disparador = UNCalendarNotificationTrigger(dateMatching: c, repeats: true)
            }
            try? await centro.add(UNNotificationRequest(identifier: a.identificador, content: contenido, trigger: disparador))
        }
    }

    @MainActor
    private static func texto(de t: Tarea) -> String {
        let manana = t.aviso == .unDia
        var partes: [String] = []
        if t.tieneHora {
            partes.append("\(manana ? "Mañana" : "Hoy") a las \(t.horaTexto)")
        } else {
            partes.append(manana ? "Para mañana" : "Para hoy")
        }
        if !t.primeraLineaNotas.isEmpty { partes.append(t.primeraLineaNotas) }
        return partes.joined(separator: " · ")
    }

    /// Botón "Hecha" del aviso.
    @MainActor
    static func marcarHecha(tareaID: String, dia: String?) async {
        let contexto = Almacen.contenedor.mainContext
        let tareas = (try? contexto.fetch(FetchDescriptor<Tarea>())) ?? []
        guard let t = tareas.first(where: { $0.uid.uuidString == tareaID }) else { return }
        if t.repeticion == .nunca {
            t.completada = true
        } else {
            let cal = Almacen.fechas.calendario
            let referencia = t.aviso == .unDia ? (cal.date(byAdding: .day, value: 1, to: Date()) ?? Date()) : Date()
            let k = dia ?? Almacen.fechas.clave(referencia)
            if !t.diasCompletados.contains(k) { t.diasCompletados.append(k) }
        }
        try? contexto.save()
        await reprogramar()
    }

    /// Botón "Recordar en 10 min" del aviso.
    static func posponer(_ original: UNNotificationContent) async {
        guard let copia = original.mutableCopy() as? UNMutableNotificationContent else { return }
        let disparador = UNTimeIntervalNotificationTrigger(timeInterval: 600, repeats: false)
        let peticion = UNNotificationRequest(identifier: prefijoPospuesto + UUID().uuidString, content: copia, trigger: disparador)
        try? await UNUserNotificationCenter.current().add(peticion)
    }

    static func pedirRefrescoEnSegundoPlano() {
        let peticion = BGAppRefreshTaskRequest(identifier: idRefresco)
        peticion.earliestBeginDate = Date().addingTimeInterval(6 * 3600)
        try? BGTaskScheduler.shared.submit(peticion)
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        Avisos.registrarCategorias()
        return true
    }

    // Con la app abierta, el aviso también se muestra.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let contenido = response.notification.request.content
        let tarea = contenido.userInfo["tarea"] as? String
        let dia = contenido.userInfo["dia"] as? String
        let accion = response.actionIdentifier
        Task { @MainActor in
            if accion == Avisos.accionHecha, let tarea {
                await Avisos.marcarHecha(tareaID: tarea, dia: dia)
            } else if accion == Avisos.accionPosponer {
                await Avisos.posponer(contenido)
            }
            completionHandler()
        }
    }
}
