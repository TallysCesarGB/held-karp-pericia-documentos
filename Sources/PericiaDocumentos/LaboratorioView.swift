import SwiftUI
import AppKit
import MontagemCore

/// Tela onde cada algoritmo é executado separadamente. Os cards são compactos para a simulação
/// ficar em evidência; o ranking detalhado aparece ao final.
struct LaboratorioView: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        let temResultados = !modelo.execucoesAtuais.isEmpty
        let mostrarRanking = modelo.rankingVisivel && !modelo.rodandoTodos && temResultados
        ZStack {
            VStack(spacing: 16) {
                HStack(alignment: .top, spacing: 16) {
                    PainelAlgoritmos()
                    Spacer(minLength: 16)
                    if mostrarRanking {
                        RankingDetalhado()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else {
                        VStack(alignment: .trailing, spacing: 12) {
                            PainelGrafo2D()
                            CartaoMontagem()
                        }
                    }
                }
                Spacer(minLength: 0)
                HStack(alignment: .bottom) {
                    LegendaExecucao()
                    Spacer()
                    if temResultados && !modelo.rodandoTodos && !mostrarRanking {
                        Button {
                            modelo.rankingVisivel = true
                        } label: {
                            Label("Ver ranking", systemImage: "trophy.fill")
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Paleta.cor(Paleta.principal))
                        .controlSize(.large)
                    }
                }
            }
            if let falha = modelo.falha {
                AvisoFalha(execucao: falha)
                    .transition(.scale(scale: 1.3).combined(with: .opacity))
            }
        }
        .animation(.smooth(duration: 0.4), value: mostrarRanking)
        .animation(.spring(duration: 0.35, bounce: 0.3), value: modelo.falha?.id)
    }
}

/// Aviso exibido por 1,25 s quando um algoritmo não consegue concluir (força bruta no problema grande).
struct AvisoFalha: View {
    let execucao: Execucao

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: Tema.simboloFalha)
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(Paleta.cor(Paleta.proibido))
            Text(Tema.tituloFalha)
                .font(Tema.fonte(34, peso: .heavy))
                .foregroundStyle(Paleta.cor(Paleta.proibido))
                .padding(.horizontal, 18)
                .padding(.vertical, 6)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Paleta.cor(Paleta.proibido), lineWidth: 4))
                .rotationEffect(.degrees(-4))
            Text(execucao.algoritmo.nome).font(Tema.fonte(17, peso: .bold))
            Text(execucao.observacao)
                .font(Tema.fonte(14))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 460)
        }
        .padding(28)
        .glassEffect(.regular.tint(Paleta.cor(Paleta.proibido).opacity(0.12)), in: .rect(cornerRadius: 26))
    }
}

// MARK: - Cards compactos

struct PainelAlgoritmos: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        @Bindable var modelo = modelo
        let ocupado = !modelo.executando.isEmpty || modelo.rodandoTodos
        GlassEffectContainer(spacing: 8) {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: Tema.simbolo).foregroundStyle(Paleta.cor(Paleta.principal))
                        Text(Tema.nomeLaboratorio).font(Tema.fonte(15, peso: .bold))
                        Spacer()
                        Button {
                            Task { await modelo.executarTodos() }
                        } label: {
                            Label("Executar todos", systemImage: "play.fill")
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Paleta.cor(Paleta.principal))
                        .disabled(ocupado)
                        Button {
                            modelo.limparLaboratorio()
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.glass)
                        .help("Limpar resultados")
                        .disabled(ocupado || modelo.execucoesAtuais.isEmpty)
                    }
                    .controlSize(.small)
                    HStack(spacing: 6) {
                        Image(systemName: "tortoise.fill").font(.caption).foregroundStyle(.secondary)
                        Slider(value: $modelo.velocidade, in: 0.25...3)
                        Image(systemName: "hare.fill").font(.caption).foregroundStyle(.secondary)
                        Text("\(modelo.velocidade, specifier: "%.2g")×")
                            .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                            .frame(width: 34)
                    }
                    .controlSize(.small)
                    .help("Velocidade da animação")
                    if modelo.grafo.n > 10 {
                        Stepper(value: $modelo.limiteForcaBruta, in: 1...30, step: 1) {
                            Text("Limite da força bruta: \(Int(modelo.limiteForcaBruta)) s")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .controlSize(.small)
                        .disabled(ocupado)
                    }
                }
                .padding(12)
                .glassEffect(.regular, in: .rect(cornerRadius: 16))

                ForEach(AlgoritmoID.allCases) { a in
                    CartaoAlgoritmo(algoritmo: a)
                }
            }
        }
        .frame(width: 340)
    }
}

struct CartaoAlgoritmo: View {
    @Environment(ModeloSimulacao.self) private var modelo
    let algoritmo: AlgoritmoID

    var body: some View {
        let execucao = modelo.execucoesAtuais[algoritmo]
        let rodando = modelo.executando.contains(algoritmo)
        let selecionado = modelo.selecionadoLab == algoritmo && execucao != nil
        HStack(spacing: 10) {
            Image(systemName: algoritmo.simbolo)
                .frame(width: 20)
                .foregroundStyle(selecionado ? Paleta.cor(Paleta.principal) : .secondary)
            VStack(alignment: .leading, spacing: 0) {
                Text(algoritmo.nome).font(.callout.weight(.semibold))
                Text(algoritmo.complexidade).font(.caption2.monospaced()).foregroundStyle(.secondary)
            }
            Spacer(minLength: 6)
            if rodando {
                ProgressView().controlSize(.small)
            } else if let e = execucao {
                VStack(alignment: .trailing, spacing: 0) {
                    Text(e.custo.map { "\($0)" } ?? "—")
                        .font(.callout.weight(.bold).monospacedDigit())
                        .foregroundStyle(e.custo == nil ? Paleta.cor(Paleta.proibido) : .primary)
                    Text(e.completa ? Fmt.ms(e.tempoMs) : "\(Tema.seloFalha.lowercased()) · \(Fmt.grande(e.operacoes)) testadas")
                        .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            Button {
                Task { await modelo.executarNoLaboratorio(algoritmo) }
            } label: {
                Image(systemName: execucao == nil ? "play.fill" : "arrow.clockwise")
                    .font(.caption)
                    .frame(width: 14, height: 14)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.small)
            .disabled(!modelo.executando.isEmpty || modelo.rodandoTodos)
            .help(execucao == nil ? "Executar" : "Executar de novo")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .contentShape(.rect(cornerRadius: 14))
        .glassEffect(selecionado ? .regular.tint(Paleta.cor(Paleta.principal).opacity(0.28)).interactive() : .regular.interactive(),
                     in: .rect(cornerRadius: 14))
        .onTapGesture { modelo.selecionar(algoritmo) }
    }
}

/// Faixa discreta mostrando o que a cena está exibindo agora.
struct LegendaExecucao: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        if modelo.analisando, let q = modelo.quadro {
            // Análise em andamento: o que está piscando agora
            HStack(spacing: 12) {
                Image(systemName: "waveform.path.ecg")
                    .foregroundStyle(Paleta.cor(Paleta.principal))
                    .symbolEffect(.pulse)
                VStack(alignment: .leading, spacing: 2) {
                    Text(q.titulo).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Text(q.narracao)
                        .font(.callout.monospacedDigit())
                        .lineLimit(2)
                        .contentTransition(.opacity)
                }
                .frame(minWidth: 360, maxWidth: 560, alignment: .leading)
                HStack(spacing: 10) {
                    chip(Paleta.principal, "analisando")
                    chip(Paleta.comparacao, "melhor até agora")
                    chip(Paleta.proibido, "incompatível")
                }
                .font(.caption2)
                Button("Pular") { modelo.pularAnalise() }
                    .buttonStyle(.glass)
                    .controlSize(.small)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .glassEffect(.regular, in: .capsule)
        } else if let a = modelo.selecionadoLab, let e = modelo.execucoesAtuais[a] {
            HStack(spacing: 10) {
                Image(systemName: a.simbolo).foregroundStyle(Paleta.cor(Paleta.principal))
                Text(a.nome).font(.callout.weight(.semibold))
                Text("custo \(e.custo.map { "\($0)" } ?? "—") · \(Fmt.ms(e.tempoMs))")
                    .font(.callout.monospacedDigit()).foregroundStyle(.secondary)
                if modelo.rodandoTodos {
                    Divider().frame(height: 14)
                    Text("\(modelo.execucoesAtuais.count)/\(AlgoritmoID.allCases.count)")
                        .font(.callout.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .glassEffect(.regular, in: .capsule)
            .id(a)
            .transition(.opacity)
        } else if !modelo.executando.isEmpty {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Executando…").font(.callout)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .glassEffect(.regular, in: .capsule)
        }
    }
}

private func chip(_ c: NSColor, _ t: String) -> some View {
    HStack(spacing: 4) {
        Capsule().fill(Paleta.cor(c)).frame(width: 12, height: 4)
        Text(t).foregroundStyle(.secondary)
    }
}

// MARK: - Ranking detalhado (aparece no final)

struct RankingDetalhado: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        let lista = modelo.rankingAtual
        let referencia = modelo.custoReferencia
        let maiorCusto = lista.compactMap(\.custo).max() ?? 1
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: "trophy.fill")
                    .font(.title2)
                    .foregroundStyle(Color(red: 1, green: 0.8, blue: 0.25))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ranking final").font(Tema.fonte(20, peso: .bold))
                    Text("\(modelo.grafo.nome) · \(lista.count) de \(AlgoritmoID.allCases.count) executados")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    modelo.rankingVisivel = false
                } label: {
                    Image(systemName: "xmark").frame(width: 14, height: 14)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .help("Fechar e voltar para a simulação")
            }
            if let v = lista.first, let c = v.custo {
                HStack(spacing: 4) {
                    Text("Vencedor:").foregroundStyle(.secondary)
                    Text(v.algoritmo.nome).bold()
                    Text("· custo \(c) em \(Fmt.ms(v.tempoMs))").foregroundStyle(.secondary)
                }
                .font(.callout)
            }
            ViewThatFits(in: .vertical) {
                linhas(lista, referencia: referencia, maiorCusto: maiorCusto)
                ScrollView { linhas(lista, referencia: referencia, maiorCusto: maiorCusto) }
                    .scrollIndicators(.automatic)
            }
            Text("Critério: sequência válida → menor custo → execução completa → menor tempo. Clique numa linha para ver a sequência.")
                .font(.caption2).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(width: 500)
        .glassEffect(.regular.tint(Tema.tintaVidro), in: .rect(cornerRadius: 24))
    }

    private func linhas(_ lista: [Execucao], referencia: Int?, maiorCusto: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(lista.enumerated()), id: \.element.id) { pos, e in
                LinhaRanking(posicao: pos + 1, execucao: e, referencia: referencia, maiorCusto: maiorCusto,
                             selecionado: modelo.selecionadoLab == e.algoritmo)
                    .contentShape(.rect)
                    .onTapGesture { modelo.selecionar(e.algoritmo) }
                if pos < lista.count - 1 { Divider().opacity(0.5) }
            }
        }
    }
}

struct LinhaRanking: View {
    let posicao: Int
    let execucao: Execucao
    let referencia: Int?
    let maiorCusto: Int
    let selecionado: Bool

    var body: some View {
        let e = execucao
        HStack(alignment: .top, spacing: 10) {
            Medalha(posicao: posicao, valida: e.valida)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(e.algoritmo.nome)
                        .font(.callout.weight(selecionado ? .bold : .semibold))
                        .fixedSize()
                    SeloExecucao(execucao: e, referencia: referencia)
                    Spacer(minLength: 8)
                    Text(e.custo.map { "\($0)" } ?? "—")
                        .font(.title3.weight(.bold).monospacedDigit())
                }
                HStack(spacing: 14) {
                    Label(Fmt.ms(e.tempoMs), systemImage: "stopwatch")
                    Label("\(Fmt.grande(e.operacoes)) \(e.rotuloOperacoes)", systemImage: "number")
                    if let g = e.gap(em: referencia) {
                        Text(g < 0.05 ? "gap 0%" : "gap +\(Fmt.num(g, casas: 1))%")
                            .foregroundStyle(g < 0.05 ? Paleta.cor(Paleta.arvore) : Paleta.cor(Paleta.comparacao))
                    }
                }
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                BarraCusto(execucao: e, maiorCusto: maiorCusto, referencia: referencia)
                    .frame(height: 5)
                Text(e.observacao)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(8)
        .background(selecionado ? Paleta.cor(Paleta.principal).opacity(0.12) : .clear, in: .rect(cornerRadius: 12))
    }
}

struct Medalha: View {
    let posicao: Int
    let valida: Bool

    var body: some View {
        let cores: [Color] = [Color(red: 1, green: 0.8, blue: 0.25), Color(white: 0.8), Color(red: 0.8, green: 0.5, blue: 0.25)]
        if posicao <= 3 && valida {
            Image(systemName: "medal.fill")
                .font(.title3)
                .foregroundStyle(cores[posicao - 1])
        } else {
            Text("\(posicao)º").font(.headline.monospacedDigit()).foregroundStyle(.secondary)
        }
    }
}

struct BarraCusto: View {
    let execucao: Execucao
    let maiorCusto: Int
    let referencia: Int?

    var body: some View {
        GeometryReader { geo in
            let fracao = execucao.custo.map { CGFloat($0) / CGFloat(max(maiorCusto, 1)) } ?? 1
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.08))
                Capsule()
                    .fill(cor.opacity(0.9))
                    .frame(width: max(6, geo.size.width * fracao))
            }
        }
    }

    private var cor: Color {
        guard let c = execucao.custo else { return Paleta.cor(Paleta.proibido) }
        if !execucao.completa { return Paleta.cor(Paleta.candidata) }
        return c == referencia ? Paleta.cor(Paleta.arvore) : Paleta.cor(Paleta.comparacao)
    }
}

struct SeloExecucao: View {
    let execucao: Execucao
    let referencia: Int?

    var body: some View {
        let cls = classificacao
        let cor = cls.1
        Text(cls.0)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .foregroundStyle(cor)
            .background(cor.opacity(0.18), in: .capsule)
    }

    private var classificacao: (String, Color) {
        let e = execucao
        if !e.valida && !e.completa { return (Tema.seloFalha, Paleta.cor(Paleta.proibido)) }
        if !e.valida { return ("SEM SOLUÇÃO", Paleta.cor(Paleta.proibido)) }
        if !e.completa { return ("PARCIAL", Paleta.cor(Paleta.comparacao)) }
        if e.exato { return ("ÓTIMO", Paleta.cor(Paleta.arvore)) }
        if let c = e.custo, c == referencia { return ("ÓTIMO (sorte)", Paleta.cor(Paleta.arvore)) }
        return ("HEURÍSTICA", Paleta.cor(Paleta.candidata))
    }
}
