import Foundation

/// Lo que necesita el planificador de cada tarea.
public struct TareaParaAvisos: Sendable {
    public var id: String
    public var regla: Regla
    /// Solo cuenta en las tareas que no se repiten.
    public var completada: Bool
    /// Claves ("2027-01-04") de las repeticiones ya hechas.
    public var diasCompletados: Set<String>

    public init(id: String, regla: Regla, completada: Bool, diasCompletados: Set<String>) {
        self.id = id
        self.regla = regla
        self.completada = completada
        self.diasCompletados = diasCompletados
    }
}

/// Un aviso que hay que dejar programado en el iPhone.
public struct AvisoPlanificado: Equatable, Sendable {
    public enum Cuando: Equatable, Sendable {
        /// Suena una sola vez en esa fecha y hora.
        case unaVez(Date)
        /// Suena siempre que coincidan esos campos (hora, minuto, día de la semana...).
        case repetido(DateComponents)
    }

    public var identificador: String
    public var tareaID: String
    /// Día de la tarea al que se refiere (solo en los avisos de una vez).
    public var dia: String?
    public var cuando: Cuando

    public init(identificador: String, tareaID: String, dia: String?, cuando: Cuando) {
        self.identificador = identificador
        self.tareaID = tareaID
        self.dia = dia
        self.cuando = cuando
    }
}

extension Fechas {
    /// Calcula todos los avisos a programar.
    ///
    /// iOS solo guarda 64 avisos pendientes por app, así que:
    /// - las tareas que se repiten y ya han empezado usan un aviso repetido (1 hueco, sirve para siempre);
    /// - las que se repiten pero empiezan más adelante llevan avisos sueltos para sus primeras veces
    ///   (cuando empiecen, al abrir la app pasan a aviso repetido);
    /// - las de una vez llevan su aviso suelto, por orden de fecha, hasta llenar `maximo`.
    public func planAvisos(_ tareas: [TareaParaAvisos], ahora: Date,
                           maximo: Int = 60, primerasVeces: Int = 8) -> [AvisoPlanificado] {
        var repetidos: [AvisoPlanificado] = []
        var sueltos: [(fecha: Date, aviso: AvisoPlanificado)] = []
        let hoy = calendario.startOfDay(for: ahora)

        for t in tareas {
            let r = t.regla
            guard r.aviso != .ninguno else { continue }

            if r.repeticion == .nunca {
                guard !t.completada, let f = momentoAviso(r, enDia: r.inicio), f > ahora else { continue }
                let k = clave(r.inicio)
                sueltos.append((f, AvisoPlanificado(identificador: "\(t.id)|\(k)", tareaID: t.id, dia: k, cuando: .unaVez(f))))
                continue
            }

            let empieza = calendario.startOfDay(for: r.inicio)
            if empieza <= hoy {
                for (i, c) in componentesRepetidos(r).enumerated() {
                    repetidos.append(AvisoPlanificado(identificador: "\(t.id)|r\(i)", tareaID: t.id, dia: nil, cuando: .repetido(c)))
                }
            } else {
                guard let hasta = calendario.date(byAdding: .day, value: 400, to: empieza) else { continue }
                var n = 0
                for d in dias(r, desde: empieza, hasta: hasta) {
                    if n >= primerasVeces { break }
                    let k = clave(d)
                    if t.diasCompletados.contains(k) { continue }
                    guard let f = momentoAviso(r, enDia: d), f > ahora else { continue }
                    sueltos.append((f, AvisoPlanificado(identificador: "\(t.id)|\(k)", tareaID: t.id, dia: k, cuando: .unaVez(f))))
                    n += 1
                }
            }
        }

        sueltos.sort { $0.fecha < $1.fecha }
        let primeros = Array(repetidos.prefix(maximo))
        let hueco = max(0, maximo - primeros.count)
        return primeros + sueltos.prefix(hueco).map { $0.aviso }
    }

    /// Campos de fecha para un aviso que se repite (uno por cada día de lunes a viernes en "laborables").
    public func componentesRepetidos(_ r: Regla) -> [DateComponents] {
        let d0 = calendario.startOfDay(for: r.inicio)
        func campos(_ dia: Date, _ c: Set<Calendar.Component>) -> DateComponents? {
            guard let f = momentoAviso(r, enDia: dia) else { return nil }
            return calendario.dateComponents(c, from: f)
        }
        switch r.repeticion {
        case .nunca:
            return []
        case .diaria:
            return [campos(d0, [.hour, .minute])].compactMap { $0 }
        case .semanal:
            return [campos(d0, [.weekday, .hour, .minute])].compactMap { $0 }
        case .mensual:
            return [campos(d0, [.day, .hour, .minute])].compactMap { $0 }
        case .anual:
            return [campos(d0, [.month, .day, .hour, .minute])].compactMap { $0 }
        case .laborables:
            var res: [DateComponents] = []
            var vistos = Set<Int>()
            var d = d0
            for _ in 0..<14 {
                let ds = calendario.component(.weekday, from: d)
                if (2...6).contains(ds), !vistos.contains(ds), let c = campos(d, [.weekday, .hour, .minute]) {
                    res.append(c)
                    vistos.insert(ds)
                }
                guard let siguiente = calendario.date(byAdding: .day, value: 1, to: d) else { break }
                d = siguiente
            }
            return res
        }
    }
}
