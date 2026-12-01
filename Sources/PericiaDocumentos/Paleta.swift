import SwiftUI
import AppKit

/// Cores compartilhadas entre o grafo 2D (SwiftUI) e a cena 3D (RealityKit).
/// As que dependem do ambiente (fundo claro do microscópio, quadro de cortiça…) vêm do tema.
enum Paleta {
    static let fundo = Tema.corFundo2D
    static let aresta = Tema.corAresta
    static let no = Tema.corContornoNo
    static let texto = Tema.corTexto
    static let inicio = NSColor(red: 0.47, green: 0.29, blue: 0.29, alpha: 1)
    static let inicioDestaque = NSColor(red: 1.00, green: 0.45, blue: 0.45, alpha: 1)
    static let principal = Tema.corRota
    static let comparacao = NSColor(red: 1.00, green: 0.55, blue: 0.15, alpha: 1)
    static let candidata = Tema.corCandidata
    static let arvore = NSColor(red: 0.20, green: 0.78, blue: 0.42, alpha: 1)
    static let proibido = Tema.corProibido

    static func cor(_ c: NSColor) -> Color { Color(nsColor: c) }
}
