import SwiftUI
import SwiftData

@main
struct AgendaApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegado
    @Environment(\.scenePhase) private var fase

    var body: some Scene {
        WindowGroup {
            PantallaPrincipal()
                .task {
                    await Avisos.pedirPermiso()
                    await Avisos.reprogramar()
                }
        }
        .modelContainer(Almacen.contenedor)
        .onChange(of: fase) { _, nueva in
            switch nueva {
            case .active:
                Task { await Avisos.reprogramar() }
            case .background:
                Avisos.pedirRefrescoEnSegundoPlano()
            default:
                break
            }
        }
        // De vez en cuando iOS despierta la app para dejar los avisos al día aunque no la abras.
        .backgroundTask(.appRefresh(Avisos.idRefresco)) {
            await Avisos.reprogramar()
            Avisos.pedirRefrescoEnSegundoPlano()
        }
    }
}

struct PantallaPrincipal: View {
    var body: some View {
        TabView {
            HoyView()
                .tabItem { Label("Hoy", systemImage: "checklist") }
            CalendarioView()
                .tabItem { Label("Calendario", systemImage: "calendar") }
            ProximasView()
                .tabItem { Label("Próximas", systemImage: "list.bullet.rectangle") }
        }
    }
}
