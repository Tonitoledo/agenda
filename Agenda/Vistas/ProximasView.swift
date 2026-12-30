import SwiftUI
import SwiftData

/// Lo que viene en los próximos 60 días, agrupado por día.
struct ProximasView: View {
    @Query(sort: \Tarea.inicio) private var tareas: [Tarea]
    @State private var creando = false
    @State private var editando: Tarea?

    private struct DiaConTareas: Identifiable {
        let dia: Date
        let tareas: [Tarea]
        var id: Date { dia }
    }

    var body: some View {
        let cal = Almacen.fechas.calendario
        let hoy = cal.startOfDay(for: Date())
        let dias: [DiaConTareas] = (0..<60).compactMap { i in
            guard let d = cal.date(byAdding: .day, value: i, to: hoy) else { return nil }
            let lista = tareas.filter { $0.ocurre(en: d) }.ordenadasPorHora()
            return lista.isEmpty ? nil : DiaConTareas(dia: d, tareas: lista)
        }

        return NavigationStack {
            List {
                if dias.isEmpty {
                    ContentUnavailableView("Nada en los próximos días",
                                           systemImage: "calendar.badge.checkmark",
                                           description: Text("Pulsa + para apuntar algo."))
                }
                ForEach(dias) { grupo in
                    Section(tituloDia(grupo.dia)) {
                        ForEach(grupo.tareas) { t in
                            FilaTarea(tarea: t, dia: grupo.dia) { editando = t }
                        }
                    }
                }
            }
            .navigationTitle("Próximas")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { creando = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Nueva tarea")
                }
            }
            .sheet(isPresented: $creando) { EditorTareaView(tarea: nil, diaInicial: hoy) }
            .sheet(item: $editando) { t in EditorTareaView(tarea: t, diaInicial: t.inicio) }
        }
    }
}
