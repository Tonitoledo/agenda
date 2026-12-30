import SwiftUI
import SwiftData

/// Lo del día a día: atrasadas, hoy y mañana.
struct HoyView: View {
    @Query(sort: \Tarea.inicio) private var tareas: [Tarea]
    @State private var creando = false
    @State private var editando: Tarea?
    @State private var avisosDesactivados = false

    var body: some View {
        let cal = Almacen.fechas.calendario
        let hoy = cal.startOfDay(for: Date())
        let manana = cal.date(byAdding: .day, value: 1, to: hoy) ?? hoy
        let atrasadas = tareas.filter { $0.repeticion == .nunca && !$0.completada && cal.startOfDay(for: $0.inicio) < hoy }
        let deHoy = tareas.filter { $0.ocurre(en: hoy) }.ordenadasPorHora()
        let deManana = tareas.filter { $0.ocurre(en: manana) }.ordenadasPorHora()

        return NavigationStack {
            List {
                if avisosDesactivados {
                    Section {
                        Label("Los avisos están desactivados. Actívalos en Ajustes › Notificaciones › Agenda.",
                              systemImage: "bell.slash")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }
                }
                if !atrasadas.isEmpty {
                    Section("Atrasadas") {
                        ForEach(atrasadas) { t in
                            FilaTarea(tarea: t, dia: t.inicio, mostrarFecha: true) { editando = t }
                        }
                    }
                }
                Section {
                    if deHoy.isEmpty {
                        Text("Nada para hoy. Pulsa + para apuntar algo.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(deHoy) { t in
                        FilaTarea(tarea: t, dia: hoy) { editando = t }
                    }
                } header: {
                    Text(hoy.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                }
                if !deManana.isEmpty {
                    Section("Mañana") {
                        ForEach(deManana) { t in
                            FilaTarea(tarea: t, dia: manana) { editando = t }
                        }
                    }
                }
            }
            .navigationTitle("Hoy")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { creando = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Nueva tarea")
                }
            }
            .sheet(isPresented: $creando) { EditorTareaView(tarea: nil, diaInicial: hoy) }
            .sheet(item: $editando) { t in EditorTareaView(tarea: t, diaInicial: t.inicio) }
            .task { avisosDesactivados = !(await Avisos.permitidos()) }
        }
    }
}
