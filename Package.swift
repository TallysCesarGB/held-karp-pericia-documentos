// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "PericiaDocumentos",
    platforms: [
        .macOS(.v26) // Liquid Glass exige macOS 26
    ],
    products: [
        .executable(name: "PericiaDocumentos", targets: ["PericiaDocumentos"])
    ],
    targets: [
        // Algoritmos puros (caminho Hamiltoniano): força bruta, guloso com retrocesso, Held-Karp
        .target(name: "MontagemCore"),
        .executableTarget(name: "PericiaDocumentos", dependencies: ["MontagemCore"]),
        .testTarget(name: "MontagemCoreTests", dependencies: ["MontagemCore"])
    ],
    swiftLanguageModes: [.v5]
)
