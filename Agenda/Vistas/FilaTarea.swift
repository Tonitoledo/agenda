import SwiftUI
import SwiftData

/// Una tarea en una lista: círculo para marcarla como hecha y toque para editarla.
struct FilaTarea: View {
    @Environment(\.modelContext) private var contexto
    let tarea: Tarea
    let dia: Date
    let mostrarFecha: Bool
    let alEditar: () -> Void

    init(tarea: Tarea, dia: Date, mostrarFecha: Bool = false, alEditar: @escaping () -> Void) {
        self.tarea = tarea
        self.dia = dia
        self.mostrarFecha = mostrarFecha
        self.alEditar = alEditar
    }

    var body: some View {
        let hecha = tarea.hecha(en: dia)
        HStack(spacing: 12) {
            Button {
                withAnimation { tarea.alternarHecha(en: dia) }
                try? contexto.save()
                Task { await Avisos.reprogramar() }
            } label: {
                Image(systemName: hecha ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(hecha ? Color.green : Color.secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(tarea.titulo)
                    .strikethrough(hecha)
                    .foregroundStyle(hecha ? .secondary : .primary)
                HStack(spacing: 5) {
                    Text(detalle)
                    if tarea.repeticion != .nunca { Image(systemName: "repeat") }
                    if tarea.aviso != .ninguno { Image(systemName: "bell.fill") }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .onTapGesture { alEditar() }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                contexto.delete(tarea)
                try? contexto.save()
                Task { await Avisos.reprogramar() }
            } label: {
                Label("Borrar", systemImage: "trash")
            }
        }
    }

    private var detalle: String {
        var partes: [String] = []
        if mostrarFecha { partes.append(dia.formatted(.dateTime.day().month(.abbreviated))) }
        partes.append(tarea.horaTexto)
        if !tarea.primeraLineaNotas.isEmpty { partes.append(tarea.primeraLineaNotas) }
        return partes.joined(separator: " · ")
    }
}

/// Encabezado de un día: "Hoy", "Mañana" o "jueves, 7 de enero".
func tituloDia(_ dia: Date) -> String {
    let cal = Almacen.fechas.calendario
    if cal.isDateInToday(dia) { return "Hoy" }
    if cal.isDateInTomorrow(dia) { return "Mañana" }
    if cal.isDateInYesterday(dia) { return "Ayer" }
    return dia.formatted(.dateTime.weekday(.wide).day().month(.wide))
}
