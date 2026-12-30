import SwiftUI
import SwiftData

/// Vista de mes: un punto en los días con tareas; al tocar un día salen sus tareas debajo.
struct CalendarioView: View {
    @Query(sort: \Tarea.inicio) private var tareas: [Tarea]
    @State private var mes: Date = Almacen.fechas.calendario.dateInterval(of: .month, for: Date())?.start ?? Date()
    @State private var seleccionado: Date = Almacen.fechas.calendario.startOfDay(for: Date())
    @State private var creando = false
    @State private var editando: Tarea?

    private var cal: Calendar { Almacen.fechas.calendario }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                cabecera
                cuadricula
                Divider().padding(.top, 8)
                List {
                    Section(tituloDia(seleccionado)) {
                        let delDia = tareas.filter { $0.ocurre(en: seleccionado) }.ordenadasPorHora()
                        if delDia.isEmpty {
                            Text("Sin tareas este día").foregroundStyle(.secondary)
                        }
                        ForEach(delDia) { t in
                            FilaTarea(tarea: t, dia: seleccionado) { editando = t }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Calendario")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hoy") {
                        seleccionado = cal.startOfDay(for: Date())
                        mes = cal.dateInterval(of: .month, for: Date())?.start ?? mes
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { creando = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Nueva tarea")
                }
            }
            .sheet(isPresented: $creando) { EditorTareaView(tarea: nil, diaInicial: seleccionado) }
            .sheet(item: $editando) { t in EditorTareaView(tarea: t, diaInicial: t.inicio) }
        }
    }

    private var cabecera: some View {
        HStack {
            Button { cambiarMes(-1) } label: { Image(systemName: "chevron.left").padding(8) }
                .accessibilityLabel("Mes anterior")
            Spacer()
            Text(mes.formatted(.dateTime.month(.wide).year()).capitalized)
                .font(.headline)
            Spacer()
            Button { cambiarMes(1) } label: { Image(systemName: "chevron.right").padding(8) }
                .accessibilityLabel("Mes siguiente")
        }
        .padding(.horizontal)
        .padding(.top, 4)
    }

    private var cuadricula: some View {
        let columnas = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
        let nombres = ["L", "M", "X", "J", "V", "S", "D"]
        let dias = celdas()
        return LazyVGrid(columns: columnas, spacing: 4) {
            ForEach(0..<7, id: \.self) { i in
                Text(nombres[i])
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            ForEach(Array(dias.enumerated()), id: \.offset) { _, dia in
                if let dia {
                    celda(dia)
                } else {
                    Color.clear.frame(height: 42)
                }
            }
        }
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30).onEnded { v in
                if v.translation.width < -40 { cambiarMes(1) }
                if v.translation.width > 40 { cambiarMes(-1) }
            }
        )
    }

    private func celda(_ dia: Date) -> some View {
        let esHoy = cal.isDateInToday(dia)
        let elegido = cal.isDate(dia, inSameDayAs: seleccionado)
        let delDia = tareas.filter { $0.ocurre(en: dia) }
        let pendientes = delDia.contains { !$0.hecha(en: dia) }
        let colorNumero: Color = elegido ? .white : (esHoy ? .accentColor : .primary)
        let colorPunto: Color = delDia.isEmpty ? .clear : (pendientes ? .accentColor : .secondary)
        return VStack(spacing: 3) {
            Text("\(cal.component(.day, from: dia))")
                .font(.callout.weight(esHoy ? .bold : .regular))
                .foregroundStyle(colorNumero)
                .frame(width: 32, height: 32)
                .background(Circle().fill(elegido ? Color.accentColor : Color.clear))
            Circle()
                .fill(colorPunto)
                .frame(width: 5, height: 5)
        }
        .frame(maxWidth: .infinity, minHeight: 42)
        .contentShape(Rectangle())
        .onTapGesture { seleccionado = dia }
    }

    /// Huecos (nil) hasta el lunes y luego los días del mes.
    private func celdas() -> [Date?] {
        guard let rango = cal.range(of: .day, in: .month, for: mes) else { return [] }
        let diaSemana = cal.component(.weekday, from: mes)   // 1 = domingo
        let hueco = (diaSemana + 5) % 7                      // lunes = 0 ... domingo = 6
        var res: [Date?] = Array(repeating: nil, count: hueco)
        for d in rango {
            if let f = cal.date(byAdding: .day, value: d - 1, to: mes) { res.append(f) }
        }
        return res
    }

    private func cambiarMes(_ n: Int) {
        if let m = cal.date(byAdding: .month, value: n, to: mes) {
            withAnimation(.easeInOut(duration: 0.2)) { mes = m }
        }
    }
}
