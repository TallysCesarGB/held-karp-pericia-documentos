import SwiftUI
import AppKit
import MontagemCore

/// O grafo exatamente como na imagem (mesmas posições relativas, mesmos pesos), sincronizado com a cena 3D.
struct Grafo2DView: View {
    let grafo: Grafo
    let quadro: Quadro?

    var body: some View {
        Canvas { ctx, tamanho in
            let xs = grafo.vertices.map(\.x), ys = grafo.vertices.map(\.y)
            let margem = 46.0
            let minX = xs.min()! - margem, maxX = xs.max()! + margem
            let minY = ys.min()! - margem, maxY = ys.max()! + margem
            let escala = min(tamanho.width / (maxX - minX), tamanho.height / (maxY - minY))
            let offX = (tamanho.width - (maxX - minX) * escala) / 2
            let offY = (tamanho.height - (maxY - minY) * escala) / 2
            func pt(_ v: Int) -> CGPoint {
                CGPoint(x: offX + (grafo.vertices[v].x - minX) * escala,
                        y: offY + (grafo.vertices[v].y - minY) * escala)
            }
            let q = quadro
            let raioNo = max(11, min(17, 26 * escala * 1.6))

            func linha(_ a: Int, _ b: Int, _ cor: Color, _ largura: CGFloat, tracejado: Bool = false) {
                var p = Path()
                p.move(to: pt(a))
                p.addLine(to: pt(b))
                ctx.stroke(p, with: .color(cor),
                           style: StrokeStyle(lineWidth: largura, lineCap: .round, dash: tracejado ? [5, 5] : []))
            }

            // Giros proibidos
            if q?.mostrarProibidos == true {
                for a in grafo.paresProibidos { linha(a.a, a.b, Paleta.cor(Paleta.proibido).opacity(0.35), 1, tracejado: true) }
            }
            // Arestas do grafo
            for ap in grafo.arestas {
                linha(ap.aresta.a, ap.aresta.b, Paleta.cor(Paleta.aresta).opacity(0.8), 1.4)
            }
            if let q {
                for a in q.arestasArvore { linha(a.a, a.b, Paleta.cor(Paleta.arvore), 3) }
                for a in q.arestasCandidatas { linha(a.a, a.b, Paleta.cor(Paleta.candidata), 3) }
                for (u, v) in pares(q.rotaComparacao) where u != v {
                    linha(u, v, Paleta.cor(Paleta.comparacao), 4.5)
                }
                for (u, v) in pares(q.rotaPrincipal) where u != v {
                    if grafo.existeAresta(u, v) {
                        linha(u, v, Paleta.cor(Paleta.principal), 3.2)
                    } else {
                        linha(u, v, Paleta.cor(Paleta.proibido), 3, tracejado: true)
                    }
                }
            }
            // Pesos
            for ap in grafo.arestas {
                let a = pt(ap.aresta.a), b = pt(ap.aresta.b)
                let meio = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                let texto = "\(ap.peso)"
                let w = CGFloat(texto.count) * 6.5 + 6
                ctx.fill(Path(roundedRect: CGRect(x: meio.x - w / 2, y: meio.y - 7.5, width: w, height: 15), cornerRadius: 4),
                         with: .color(Paleta.cor(Paleta.fundo).opacity(0.85)))
                ctx.draw(Text(texto).font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Paleta.cor(Paleta.texto)), at: meio)
            }
            // Vértices
            for v in 0..<grafo.n {
                let c = pt(v)
                let rect = CGRect(x: c.x - raioNo, y: c.y - raioNo, width: raioNo * 2, height: raioNo * 2)
                var contorno = Paleta.cor(Paleta.no)
                let corPlaneta = Tema.corVertice(v)
                var preenchimento: GraphicsContext.Shading = .radialGradient(
                    Gradient(colors: [Color(nsColor: corPlaneta.blended(withFraction: 0.35, of: .white) ?? corPlaneta),
                                      Color(nsColor: corPlaneta),
                                      Color(nsColor: corPlaneta.blended(withFraction: 0.6, of: .black) ?? corPlaneta)]),
                    center: CGPoint(x: c.x - raioNo * 0.35, y: c.y - raioNo * 0.35),
                    startRadius: 0, endRadius: raioNo * 1.5)
                if v == 0 { contorno = Paleta.cor(Paleta.inicioDestaque) }
                if let q {
                    if q.nosVisitados.contains(v) { contorno = Paleta.cor(Paleta.principal) }
                    if q.nosCandidatos.contains(v) { contorno = Paleta.cor(Paleta.candidata) }
                    if q.noAtual == v { contorno = .white }
                    if q.noTravado == v { contorno = Paleta.cor(Paleta.proibido); preenchimento = .color(Paleta.cor(Paleta.proibido).opacity(0.7)) }
                }
                let forma = Tema.nosQuadrados
                    ? Path(roundedRect: rect, cornerRadius: raioNo * 0.3)
                    : Circle().path(in: rect)
                ctx.fill(forma, with: preenchimento)
                ctx.stroke(forma, with: .color(contorno), lineWidth: q?.noAtual == v ? 3 : 2)
                var sombra = ctx
                sombra.addFilter(.shadow(color: .black.opacity(0.9), radius: 1.5))
                sombra.draw(Text("\(v + 1)").font(.system(size: raioNo * 0.95, weight: .heavy)).foregroundStyle(.white), at: c)
                if let rotulo = q?.rotulosNos[v], !rotulo.isEmpty {
                    ctx.draw(Text(rotulo).font(.system(size: 11, weight: .bold)).foregroundStyle(Paleta.cor(Paleta.arvore)),
                             at: CGPoint(x: c.x, y: c.y + raioNo + 9))
                }
            }
        }
    }

    private func pares(_ r: [Int]) -> [(Int, Int)] {
        r.count < 2 ? [] : (0..<(r.count - 1)).map { (r[$0], r[$0 + 1]) }
    }
}
