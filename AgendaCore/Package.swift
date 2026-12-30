// swift-tools-version:5.9
import PackageDescription

// Lógica de la agenda sin interfaz: repeticiones, días y cálculo de avisos.
// Va aparte para poder probarla con `swift test` sin simulador.
let package = Package(
    name: "AgendaCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "AgendaCore", targets: ["AgendaCore"])
    ],
    targets: [
        .target(name: "AgendaCore"),
        .testTarget(name: "AgendaCoreTests", dependencies: ["AgendaCore"])
    ]
)
