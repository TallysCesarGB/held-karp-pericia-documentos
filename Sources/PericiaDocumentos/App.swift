import SwiftUI
import AppKit

@main
struct MontagemApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var modelo = ModeloSimulacao()

    var body: some Scene {
        WindowGroup(Tema.nomeApp) {
            ContentView()
                .environment(modelo)
                .frame(minWidth: 1180, minHeight: 740)
                .preferredColorScheme(.dark)
        }
        .defaultSize(width: 1560, height: 940)
        .commands {
            CommandMenu("Simulação") {
                Button("Reproduzir / Pausar") { modelo.alternarReproducao() }
                    .keyboardShortcut(.space, modifiers: [])
                Button("Próximo quadro") { modelo.avancar() }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                Button("Quadro anterior") { modelo.voltar() }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                Divider()
                Button("Próximo capítulo") { modelo.proximoCapitulo() }
                    .keyboardShortcut(.downArrow, modifiers: [.command])
                Button("Capítulo anterior") { modelo.capituloAnterior() }
                    .keyboardShortcut(.upArrow, modifiers: [.command])
                Divider()
                Button("Aproximar") { modelo.aproximar() }
                    .keyboardShortcut("=", modifiers: [.command])
                Button("Afastar") { modelo.afastar() }
                    .keyboardShortcut("-", modifiers: [.command])
                Button("Recentralizar câmera") { modelo.recentralizar() }
                    .keyboardShortcut("r", modifiers: [.command, .shift])
            }
        }
    }
}

/// Necessário porque o app roda como executável do Swift Package (sem Info.plist de bundle).
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
