import Foundation

/// Cada cuánto se repite una tarea.
public enum Repeticion: String, CaseIterable, Codable, Sendable, Identifiable {
    case nunca, diaria, laborables, semanal, mensual, anual

    public var id: String { rawValue }

    public var nombre: String {
        switch self {
        case .nunca: return "No se repite"
        case .diaria: return "Cada día"
        case .laborables: return "De lunes a viernes"
        case .semanal: return "Cada semana"
        case .mensual: return "Cada mes"
        case .anual: return "Cada año"
        }
    }
}

/// Cuánto antes avisa el móvil. El valor es en minutos (-1 = sin aviso).
public enum Aviso: Int, CaseIterable, Codable, Sendable, Identifiable {
    case ninguno = -1
    case enElMomento = 0
    case cincoMinutos = 5
    case quinceMinutos = 15
    case treintaMinutos = 30
    case unaHora = 60
    case dosHoras = 120
    case unDia = 1440

    public var id: Int { rawValue }

    public var nombre: String {
        switch self {
        case .ninguno: return "Sin aviso"
        case .enElMomento: return "A la hora"
        case .cincoMinutos: return "5 minutos antes"
        case .quinceMinutos: return "15 minutos antes"
        case .treintaMinutos: return "30 minutos antes"
        case .unaHora: return "1 hora antes"
        case .dosHoras: return "2 horas antes"
        case .unDia: return "1 día antes"
        }
    }

    public var minutosAntes: Int? { self == .ninguno ? nil : rawValue }
}

/// Lo que define cuándo toca una tarea.
public struct Regla: Equatable, Sendable {
    /// Primer día (y hora, si la tiene) de la tarea.
    public var inicio: Date
    public var tieneHora: Bool
    public var repeticion: Repeticion
    public var aviso: Aviso

    public init(inicio: Date, tieneHora: Bool, repeticion: Repeticion, aviso: Aviso) {
        self.inicio = inicio
        self.tieneHora = tieneHora
        self.repeticion = repeticion
        self.aviso = aviso
    }
}

/// Cálculos de fechas con un calendario fijo (gregoriano, semana de lunes a domingo).
public struct Fechas: Sendable {
    public var calendario: Calendar
    /// Hora a la que avisan las tareas que no tienen hora.
    public var horaAvisoSinHora: Int

    public static var calendarioEspanol: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "es_ES")
        c.firstWeekday = 2
        c.timeZone = .current
        return c
    }

    public init(calendario: Calendar = Fechas.calendarioEspanol, horaAvisoSinHora: Int = 9) {
        self.calendario = calendario
        self.horaAvisoSinHora = horaAvisoSinHora
    }

    /// "2027-01-04": identifica un día (para marcar como hecha una repetición concreta).
    public func clave(_ dia: Date) -> String {
        let c = calendario.dateComponents([.year, .month, .day], from: dia)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// ¿Toca la tarea ese día?
    public func ocurre(_ r: Regla, enDia dia: Date) -> Bool {
        let d0 = calendario.startOfDay(for: r.inicio)
        let d = calendario.startOfDay(for: dia)
        if d < d0 { return false }
        switch r.repeticion {
        case .nunca:
            return d == d0
        case .diaria:
            return true
        case .laborables:
            let ds = calendario.component(.weekday, from: d)   // 1 = domingo, 7 = sábado
            return (2...6).contains(ds)
        case .semanal:
            return calendario.component(.weekday, from: d) == calendario.component(.weekday, from: d0)
        case .mensual:
            // El día 31 solo toca los meses que lo tienen
            return calendario.component(.day, from: d) == calendario.component(.day, from: d0)
        case .anual:
            return calendario.component(.month, from: d) == calendario.component(.month, from: d0)
                && calendario.component(.day, from: d) == calendario.component(.day, from: d0)
        }
    }

    /// Fecha y hora de la tarea ese día (si no tiene hora, el comienzo del día).
    public func momento(_ r: Regla, enDia dia: Date) -> Date {
        let base = calendario.startOfDay(for: dia)
        guard r.tieneHora else { return base }
        let h = calendario.dateComponents([.hour, .minute], from: r.inicio)
        return calendario.date(bySettingHour: h.hour ?? 0, minute: h.minute ?? 0, second: 0, of: base) ?? base
    }

    /// Cuándo tiene que sonar el aviso de la tarea de ese día (nil si no tiene aviso).
    public func momentoAviso(_ r: Regla, enDia dia: Date) -> Date? {
        guard let antes = r.aviso.minutosAntes else { return nil }
        let base = calendario.startOfDay(for: dia)
        let referencia: Date
        if r.tieneHora {
            referencia = momento(r, enDia: dia)
        } else {
            referencia = calendario.date(bySettingHour: horaAvisoSinHora, minute: 0, second: 0, of: base) ?? base
        }
        if antes > 0 && antes % 1440 == 0 {
            return calendario.date(byAdding: .day, value: -antes / 1440, to: referencia)
        }
        return calendario.date(byAdding: .minute, value: -antes, to: referencia)
    }

    /// Días (a las 0:00) en los que toca la tarea entre dos fechas, ambas incluidas.
    public func dias(_ r: Regla, desde: Date, hasta: Date) -> [Date] {
        let fin = calendario.startOfDay(for: hasta)
        let d0 = calendario.startOfDay(for: r.inicio)
        if r.repeticion == .nunca {
            return (d0 >= calendario.startOfDay(for: desde) && d0 <= fin) ? [d0] : []
        }
        var res: [Date] = []
        var d = max(calendario.startOfDay(for: desde), d0)
        while d <= fin {
            if ocurre(r, enDia: d) { res.append(d) }
            guard let siguiente = calendario.date(byAdding: .day, value: 1, to: d) else { break }
            d = siguiente
        }
        return res
    }
}
