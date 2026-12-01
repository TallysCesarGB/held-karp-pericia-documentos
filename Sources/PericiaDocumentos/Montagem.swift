import SwiftUI
import MontagemCore

/// Remove repetições mantendo a ordem (o leitor pode passar por uma peça já usada nos contraexemplos).
func unicos(_ r: [Int]) -> [Int] {
    var vistos = Set<Int>()
    return r.filter { vistos.insert($0).inserted }
}

/// Card que mostra a reconstrução (genoma / página) na ordem da sequência exibida agora.
struct CartaoMontagem: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        if let dados = modelo.dadosAtuais, let r = modelo.roteiro {
            let seq = unicos(modelo.quadro?.rotaPrincipal ?? [])
            let certos = acertos(seq, ordem: r.ordemCorreta)
            let n = r.grafo.n
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(Tema.tituloMontagem, systemImage: Tema.simbolo)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(certos)/\(n) na posição certa")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(certos == n ? Paleta.cor(Paleta.arvore) : .secondary)
                }
                PainelMontagem(sequencia: seq, ordem: r.ordemCorreta, dados: dados)
            }
            .padding(14)
            .frame(width: 420)
            .glassEffect(.regular.tint(Tema.tintaVidro), in: .rect(cornerRadius: 22))
            .animation(.smooth(duration: 0.25), value: seq)
        }
    }
}
