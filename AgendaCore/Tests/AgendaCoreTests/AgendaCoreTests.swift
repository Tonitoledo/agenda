import XCTest
@testable import AgendaCore

final class AgendaCoreTests: XCTestCase {
    var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Madrid")!
        c.locale = Locale(identifier: "es_ES")
        c.firstWeekday = 2
        return c
    }()
    lazy var fechas = Fechas(calendario: cal)

    func f(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ mi: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: mi))!
    }

    func regla(_ inicio: Date, hora: Bool = true, _ rep: Repeticion = .nunca, _ aviso: Aviso = .ninguno) -> Regla {
        Regla(inicio: inicio, tieneHora: hora, repeticion: rep, aviso: aviso)
    }

    // MARK: - Días

    func testClave() {
        XCTAssertEqual(fechas.clave(f(2027, 1, 4, 23, 59)), "2027-01-04")
    }

    func testSemanal() {
        let r = regla(f(2026, 12, 29, 10), .semanal)          // martes
        XCTAssertTrue(fechas.ocurre(r, enDia: f(2027, 1, 5)))   // martes
        XCTAssertFalse(fechas.ocurre(r, enDia: f(2027, 1, 4)))  // lunes
        XCTAssertFalse(fechas.ocurre(r, enDia: f(2026, 12, 22))) // antes de empezar
    }

    func testMensualDia31() {
        let r = regla(f(2027, 1, 31), hora: false, .mensual)
        XCTAssertFalse(fechas.ocurre(r, enDia: f(2027, 2, 28)))
        XCTAssertTrue(fechas.ocurre(r, enDia: f(2027, 3, 31)))
        XCTAssertFalse(fechas.ocurre(r, enDia: f(2027, 4, 30)))
    }

    func testLaborables() {
        let r = regla(f(2027, 1, 2), hora: false, .laborables)  // empieza en sábado
        XCTAssertFalse(fechas.ocurre(r, enDia: f(2027, 1, 2)))  // sábado
        XCTAssertFalse(fechas.ocurre(r, enDia: f(2027, 1, 3)))  // domingo
        XCTAssertTrue(fechas.ocurre(r, enDia: f(2027, 1, 4)))   // lunes
        XCTAssertTrue(fechas.ocurre(r, enDia: f(2027, 1, 8)))   // viernes
    }

    func testAnual() {
        let r = regla(f(2027, 3, 15), hora: false, .anual)
        XCTAssertTrue(fechas.ocurre(r, enDia: f(2028, 3, 15)))
        XCTAssertFalse(fechas.ocurre(r, enDia: f(2028, 3, 16)))
    }

    func testDias() {
        let diaria = regla(f(2027, 1, 1, 9), .diaria)
        XCTAssertEqual(fechas.dias(diaria, desde: f(2027, 1, 3), hasta: f(2027, 1, 5)).count, 3)
        let unaVez = regla(f(2027, 1, 4, 9))
        XCTAssertEqual(fechas.dias(unaVez, desde: f(2027, 1, 1), hasta: f(2027, 1, 31)), [f(2027, 1, 4)])
        XCTAssertEqual(fechas.dias(unaVez, desde: f(2027, 1, 5), hasta: f(2027, 1, 31)), [])
    }

    // MARK: - Momento del aviso

    func testMomentoAviso() {
        XCTAssertEqual(fechas.momentoAviso(regla(f(2027, 1, 4, 10, 30), .nunca, .quinceMinutos), enDia: f(2027, 1, 4)),
                       f(2027, 1, 4, 10, 15))
        XCTAssertEqual(fechas.momentoAviso(regla(f(2027, 1, 4), hora: false, .nunca, .enElMomento), enDia: f(2027, 1, 4)),
                       f(2027, 1, 4, 9, 0))
        XCTAssertEqual(fechas.momentoAviso(regla(f(2027, 1, 4, 10, 30), .nunca, .unDia), enDia: f(2027, 1, 4)),
                       f(2027, 1, 3, 10, 30))
        XCTAssertNil(fechas.momentoAviso(regla(f(2027, 1, 4, 10, 30)), enDia: f(2027, 1, 4)))
    }

    // MARK: - Plan de avisos

    func tareasDePrueba() -> [TareaParaAvisos] {
        func t(_ id: String, _ r: Regla, hecha: Bool = false, dias: Set<String> = []) -> TareaParaAvisos {
            TareaParaAvisos(id: id, regla: r, completada: hecha, diasCompletados: dias)
        }
        return [
            t("A", regla(f(2027, 1, 4, 10, 30), .nunca, .quinceMinutos)),           // hoy, futura
            t("B", regla(f(2027, 1, 3, 10, 30), .nunca, .quinceMinutos)),           // ya pasó
            t("C", regla(f(2027, 1, 5, 10, 0), .nunca, .enElMomento), hecha: true), // hecha
            t("D", regla(f(2027, 1, 1, 10, 0), .diaria, .enElMomento)),            // diaria ya empezada
            t("E", regla(f(2026, 12, 28, 8, 30), .laborables, .cincoMinutos)),      // L-V ya empezada
            t("F", regla(f(2027, 2, 1, 18, 0), .semanal, .unaHora)),               // semanal que empieza más adelante
            t("G", regla(f(2027, 1, 6, 12, 0), .nunca, .ninguno))                  // sin aviso
        ]
    }

    func testPlanAvisos() {
        let ahora = f(2027, 1, 4, 8, 0)
        let plan = fechas.planAvisos(tareasDePrueba(), ahora: ahora)
        XCTAssertEqual(plan.count, 15)   // 1 diaria + 5 laborables + A + 8 primeras de F

        let repetidos = plan.filter { if case .repetido = $0.cuando { return true } else { return false } }
        XCTAssertEqual(repetidos.map(\.identificador), ["D|r0", "E|r0", "E|r1", "E|r2", "E|r3", "E|r4"])
        if case .repetido(let c) = repetidos[0].cuando {
            XCTAssertEqual(c.hour, 10); XCTAssertEqual(c.minute, 0); XCTAssertNil(c.weekday)
        } else { XCTFail() }
        let diasSemana = repetidos.dropFirst().compactMap { a -> Int? in
            if case .repetido(let c) = a.cuando { XCTAssertEqual(c.hour, 8); XCTAssertEqual(c.minute, 25); return c.weekday }
            return nil
        }
        XCTAssertEqual(Set(diasSemana), [2, 3, 4, 5, 6])

        let sueltos = plan.filter { if case .unaVez = $0.cuando { return true } else { return false } }
        XCTAssertEqual(sueltos.first?.identificador, "A|2027-01-04")
        XCTAssertEqual(sueltos.first?.cuando, .unaVez(f(2027, 1, 4, 10, 15)))
        XCTAssertEqual(sueltos.filter { $0.tareaID == "F" }.count, 8)
        XCTAssertEqual(sueltos.first { $0.tareaID == "F" }?.cuando, .unaVez(f(2027, 2, 1, 17, 0)))
        XCTAssertFalse(plan.contains { ["B", "C", "G"].contains($0.tareaID) })
    }

    func testPlanRespetaMaximo() {
        let plan = fechas.planAvisos(tareasDePrueba(), ahora: f(2027, 1, 4, 8, 0), maximo: 7)
        XCTAssertEqual(plan.count, 7)
        XCTAssertEqual(plan.last?.identificador, "A|2027-01-04")
    }

    func testRepeticionHechaNoAvisa() {
        let r = regla(f(2027, 2, 1, 18, 0), .semanal, .unaHora)
        let t = TareaParaAvisos(id: "F", regla: r, completada: false, diasCompletados: ["2027-02-01"])
        let plan = fechas.planAvisos([t], ahora: f(2027, 1, 4, 8, 0))
        XCTAssertEqual(plan.count, 8)
        XCTAssertEqual(plan.first?.cuando, .unaVez(f(2027, 2, 8, 17, 0)))
    }
}
