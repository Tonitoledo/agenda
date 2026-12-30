import SwiftUI
import SwiftData
import AgendaCore

/// Crear o editar una tarea.
struct EditorTareaView: View {
    @Environment(\.dismiss) private var cerrar
    @Environment(\.modelContext) private var contexto
    private let tarea: Tarea?

    @State private var titulo: String
    @State private var notas: String
    @State private var dia: Date
    @State private var tieneHora: Bool
    @State private var hora: Date
    @State private var repeticion: Repeticion
    @State private var aviso: Aviso
    @State private var confirmarBorrado = false
    @FocusState private var tituloEnfocado: Bool

    init(tarea: Tarea?, diaInicial: Date) {
        self.tarea = tarea
        let cal = Almacen.fechas.calendario
        let ahora = Date()
        let siguienteHora = min(cal.component(.hour, from: ahora) + 1, 23)
        let horaPorDefecto = cal.date(bySettingHour: siguienteHora, minute: 0, second: 0, of: ahora) ?? ahora

        _titulo = State(initialValue: tarea?.titulo ?? "")
        _notas = State(initialValue: tarea?.notas ?? "")
        _dia = State(initialValue: tarea?.inicio ?? diaInicial)
        _tieneHora = State(initialValue: tarea?.tieneHora ?? false)
        _hora = State(initialValue: (tarea?.tieneHora == true) ? (tarea?.inicio ?? horaPorDefecto) : horaPorDefecto)
        _repeticion = State(initialValue: tarea?.repeticion ?? .nunca)
        _aviso = State(initialValue: tarea?.aviso ?? .ninguno)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("¿Qué tienes que hacer?", text: $titulo)
                        .focused($tituloEnfocado)
                    TextField("Notas (opcional)", text: $notas, axis: .vertical)
                        .lineLimit(1...6)
                }

                Section("Cuándo") {
                    DatePicker("Día", selection: $dia, displayedComponents: .date)
                    Toggle("A una hora concreta", isOn: $tieneHora.animation())
                    if tieneHora {
                        DatePicker("Hora", selection: $hora, displayedComponents: .hourAndMinute)
                    }
                    Picker("Repetir", selection: $repeticion) {
                        ForEach(Repeticion.allCases) { r in Text(r.nombre).tag(r) }
                    }
                }

                Section {
                    Picker("Avisarme", selection: $aviso) {
                        ForEach(Aviso.allCases) { a in Text(a.nombre).tag(a) }
                    }
                } header: {
                    Text("Aviso")
                } footer: {
                    if aviso != .ninguno && !tieneHora {
                        Text("Como no tiene hora, el aviso se calcula sobre las 9:00 de ese día.")
                    }
                }

                if tarea != nil {
                    Section {
                        Button("Borrar tarea", role: .destructive) { confirmarBorrado = true }
                    }
                }
            }
            .navigationTitle(tarea == nil ? "Nueva tarea" : "Editar tarea")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { cerrar() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { guardar() }
                        .disabled(titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onChange(of: tieneHora) { _, conHora in
                if conHora && aviso == .ninguno { aviso = .enElMomento }
            }
            .confirmationDialog("¿Borrar esta tarea?", isPresented: $confirmarBorrado, titleVisibility: .visible) {
                Button("Borrar", role: .destructive) { borrar() }
            } message: {
                if repeticion != .nunca {
                    Text("Se borrarán también todas sus repeticiones.")
                }
            }
            .onAppear {
                if tarea == nil { tituloEnfocado = true }
            }
        }
    }

    private func guardar() {
        let cal = Almacen.fechas.calendario
        var inicio = cal.startOfDay(for: dia)
        if tieneHora {
            let h = cal.dateComponents([.hour, .minute], from: hora)
            inicio = cal.date(bySettingHour: h.hour ?? 0, minute: h.minute ?? 0, second: 0, of: inicio) ?? inicio
        }
        let t: Tarea
        if let tarea {
            t = tarea
        } else {
            t = Tarea(titulo: "", inicio: inicio, tieneHora: tieneHora, repeticion: repeticion, aviso: aviso)
            contexto.insert(t)
        }
        t.titulo = titulo.trimmingCharacters(in: .whitespacesAndNewlines)
        t.notas = notas.trimmingCharacters(in: .whitespacesAndNewlines)
        t.inicio = inicio
        t.tieneHora = tieneHora
        t.repeticion = repeticion
        t.aviso = aviso
        try? contexto.save()

        let conAviso = aviso != .ninguno
        Task {
            if conAviso { await Avisos.pedirPermiso() }
            await Avisos.reprogramar()
        }
        cerrar()
    }

    private func borrar() {
        if let tarea {
            contexto.delete(tarea)
            try? contexto.save()
        }
        Task { await Avisos.reprogramar() }
        cerrar()
    }
}
