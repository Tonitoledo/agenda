import Foundation
import SwiftData
import AgendaCore

/// Todo se guarda en el propio iPhone (SwiftData), sin servidor.
enum Almacen {
    static let contenedor: ModelContainer = {
        do {
            return try ModelContainer(for: Tarea.self)
        } catch {
            fatalError("No se pudo abrir la agenda: \(error)")
        }
    }()

    static let fechas = Fechas()
}

@Model
final class Tarea {
    var uid: UUID = UUID()
    var titulo: String = ""
    var notas: String = ""
    /// Primer día (y hora, si la tiene).
    var inicio: Date = Date()
    var tieneHora: Bool = false
    var repeticionRaw: String = Repeticion.nunca.rawValue
    var avisoRaw: Int = Aviso.ninguno.rawValue
    /// Para las tareas que no se repiten.
    var completada: Bool = false
    /// Para las que se repiten: días ya hechos ("2027-01-04").
    var diasCompletados: [String] = []
    var creada: Date = Date()

    init(titulo: String, notas: String = "", inicio: Date, tieneHora: Bool, repeticion: Repeticion, aviso: Aviso) {
        self.titulo = titulo
        self.notas = notas
        self.inicio = inicio
        self.tieneHora = tieneHora
        self.repeticionRaw = repeticion.rawValue
        self.avisoRaw = aviso.rawValue
    }

    var repeticion: Repeticion {
        get { Repeticion(rawValue: repeticionRaw) ?? .nunca }
        set { repeticionRaw = newValue.rawValue }
    }

    var aviso: Aviso {
        get { Aviso(rawValue: avisoRaw) ?? .ninguno }
        set { avisoRaw = newValue.rawValue }
    }

    var regla: Regla {
        Regla(inicio: inicio, tieneHora: tieneHora, repeticion: repeticion, aviso: aviso)
    }

    func ocurre(en dia: Date) -> Bool {
        Almacen.fechas.ocurre(regla, enDia: dia)
    }

    func hecha(en dia: Date) -> Bool {
        repeticion == .nunca ? completada : diasCompletados.contains(Almacen.fechas.clave(dia))
    }

    func alternarHecha(en dia: Date) {
        if repeticion == .nunca {
            completada.toggle()
            return
        }
        let k = Almacen.fechas.clave(dia)
        if let i = diasCompletados.firstIndex(of: k) {
            diasCompletados.remove(at: i)
        } else {
            diasCompletados.append(k)
        }
    }

    /// Para ordenar dentro de un día: primero las de "todo el día", luego por hora.
    var minutosDelDia: Int {
        guard tieneHora else { return -1 }
        let c = Almacen.fechas.calendario.dateComponents([.hour, .minute], from: inicio)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    var horaTexto: String {
        tieneHora ? inicio.formatted(date: .omitted, time: .shortened) : "Todo el día"
    }

    var primeraLineaNotas: String {
        notas.split(separator: "\n").first.map(String.init) ?? ""
    }
}

extension Array where Element == Tarea {
    func ordenadasPorHora() -> [Tarea] {
        sorted { ($0.minutosDelDia, $0.creada) < ($1.minutosDelDia, $1.creada) }
    }
}
