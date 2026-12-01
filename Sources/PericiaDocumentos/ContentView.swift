import SwiftUI
import AppKit
import MontagemCore

struct ContentView: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        @Bindable var modelo = modelo
        NavigationSplitView(columnVisibility: $modelo.visibilidadeColunas) {
            BarraLateral()
                .navigationSplitViewColumnWidth(min: 250, ideal: 280, max: 340)
        } detail: {
            Palco()
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Tamanho do problema", selection: $modelo.tamanho) {
                    ForEach(ModeloSimulacao.Tamanho.allCases) { t in
                        Text(t.titulo).tag(t)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 220)
                .disabled(modelo.carregando)
            }
            ToolbarItem(placement: .primaryAction) {
                Toggle(isOn: $modelo.mostrarPaineis) {
                    Label("Painéis", systemImage: "rectangle.on.rectangle")
                }
                .help("Mostrar/ocultar os painéis de narração e do grafo 2D")
                .disabled(modelo.noLaboratorio)
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    modelo.mostrarMatriz = true
                } label: {
                    Label("Matriz de compatibilidade", systemImage: "tablecells")
                }
                .disabled(modelo.roteiro == nil)
                .help("Custos entre todos os pares (∞ = incompatíveis)")
            }
        }
        .sheet(isPresented: $modelo.mostrarMatriz) {
            if let r = modelo.roteiro { MatrizView(roteiro: r) }
        }
        .task { await modelo.iniciar() }
    }
}

// MARK: - Barra lateral

enum ItemLateral: Hashable {
    case capitulo(Capitulo)
    case laboratorio
}

struct BarraLateral: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        let selecao = Binding<ItemLateral?>(
            get: { modelo.noLaboratorio ? .laboratorio : .capitulo(modelo.capitulo) },
            set: { item in
                switch item {
                case .laboratorio?: modelo.noLaboratorio = true
                case .capitulo(let c)?:
                    modelo.noLaboratorio = false
                    modelo.capitulo = c
                case nil: break
                }
            }
        )
        List(selection: selecao) {
            Section {
                ForEach(Capitulo.allCases) { c in
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(c.rawValue + 1). \(c.titulo)").font(.headline)
                            Text(c.subtitulo).font(.caption).foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: c.simbolo)
                    }
                    .padding(.vertical, 3)
                    .tag(ItemLateral.capitulo(c))
                }
            } header: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Defesa de artigo").font(.caption).textCase(.uppercase).foregroundStyle(.secondary)
                    Text(Tema.tituloArtigo)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .textCase(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.bottom, 6)
            }

            Section("Execução") {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Tema.nomeLaboratorio).font(.headline)
                        Text("Métricas e ranking final").font(.caption).foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: Tema.simbolo)
                }
                .padding(.vertical, 3)
                .tag(ItemLateral.laboratorio)
            }

            Section(Tema.tituloSecaoLateral) {
                SecaoLateral(dados: modelo.dadosAtuais, n: modelo.grafo.n)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Legenda()
                .padding(12)
        }
    }
}

struct Legenda: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            item(Paleta.principal, "Sequência em análise / ótima")
            item(Paleta.comparacao, "Melhor até agora / heurística")
            item(Paleta.candidata, "Candidatos")
            item(Paleta.proibido, "Ligação incompatível")
        }
        .font(.caption)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 16))
    }

    private func item(_ c: NSColor, _ t: String) -> some View {
        HStack(spacing: 8) {
            Capsule().fill(Paleta.cor(c)).frame(width: 18, height: 5)
            Text(t)
        }
    }
}

// MARK: - Palco: cena 3D + painéis de vidro

struct Palco: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        ZStack {
            CenaView()
                .ignoresSafeArea()
                .backgroundExtensionEffect()

            if modelo.noLaboratorio {
                LaboratorioView()
                    .padding(20)
            } else {
                VStack(spacing: 16) {
                    HStack(alignment: .top, spacing: 16) {
                        if modelo.mostrarPaineis {
                            if modelo.barraLateralVisivel {
                                PainelNarracao()
                                    .transition(.move(edge: .leading).combined(with: .opacity))
                            }
                            Spacer(minLength: 16)
                            PainelGrafo2D()
                        } else {
                            Spacer()
                        }
                    }
                    Spacer()
                    if modelo.capitulo == .resultados, let r = modelo.roteiro {
                        HStack {
                            Spacer()
                            TabelaResultados(roteiro: r)
                        }
                    }
                    HStack(alignment: .bottom, spacing: 16) {
                        PainelMetricas()
                        Spacer(minLength: 16)
                        if modelo.capitulo != .resultados || !modelo.mostrarPaineis {
                            CartaoMontagem()
                        }
                    }
                    BarraControles()
                }
                .padding(20)
            }

            if modelo.carregando {
                VStack(spacing: 12) {
                    ProgressView().controlSize(.large)
                    Text("Rodando os algoritmos…").font(.headline)
                    Text("A força bruta é medida de verdade por 2 segundos no problema grande.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(28)
                .glassEffect(.regular, in: .rect(cornerRadius: 24))
            }
        }
        .animation(.smooth(duration: 0.35), value: modelo.versao)
        .animation(.smooth, value: modelo.carregando)
        .animation(.smooth, value: modelo.noLaboratorio)
        .animation(.smooth, value: modelo.mostrarPaineis)
        .animation(.smooth, value: modelo.barraLateralVisivel)
    }
}

struct PainelNarracao: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        let c = modelo.capitulo
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: c.simbolo)
                    .font(.title2)
                    .foregroundStyle(Paleta.cor(Paleta.principal))
                VStack(alignment: .leading, spacing: 0) {
                    Text(c.titulo).font(Tema.fonte(30, peso: .bold))
                    Text(c.subtitulo).font(Tema.fonte(13)).foregroundStyle(.secondary)
                }
            }
            if let q = modelo.quadro {
                Divider()
                Text(q.titulo)
                    .font(Tema.fonte(15, peso: .semibold))
                    .foregroundStyle(Paleta.cor(Paleta.principal))
                    .contentTransition(.opacity)
                Text(q.narracao)
                    .font(Tema.fonte(18))
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
                    .id(modelo.versao)
                    .transition(.opacity.combined(with: .offset(y: 6)))
            }
        }
        .padding(20)
        .frame(width: 460, alignment: .leading)
        .glassEffect(.regular.tint(Tema.tintaVidro), in: .rect(cornerRadius: 26))
    }
}

struct PainelGrafo2D: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        let g = modelo.grafo
        let xs = g.vertices.map(\.x), ys = g.vertices.map(\.y)
        let proporcao = (xs.max()! - xs.min()! + 92) / (ys.max()! - ys.min()! + 92)
        VStack(alignment: .leading, spacing: 6) {
            Label(Tema.tituloGrafo, systemImage: "point.3.connected.trianglepath.dotted")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Grafo2DView(grafo: g, quadro: modelo.quadro)
                .aspectRatio(proporcao, contentMode: .fit)
        }
        .padding(14)
        .frame(width: 380)
        .background(Paleta.cor(Paleta.fundo).opacity(0.55), in: .rect(cornerRadius: 24))
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

struct PainelMetricas: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                ForEach(modelo.quadro?.metricas ?? [], id: \.self) { m in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(m.rotulo).font(.caption).foregroundStyle(.secondary)
                        Text(m.valor)
                            .font(.title2.weight(.bold).monospacedDigit())
                            .contentTransition(.numericText())
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .glassEffect(m.destaque ? .regular.tint(Paleta.cor(Paleta.principal).opacity(0.35)) : .regular,
                                 in: .rect(cornerRadius: 18))
                }
            }
        }
    }
}

struct BarraControles: View {
    @Environment(ModeloSimulacao.self) private var modelo

    var body: some View {
        @Bindable var modelo = modelo
        GlassEffectContainer(spacing: 14) {
            HStack(spacing: 14) {
                HStack(spacing: 6) {
                    Button { modelo.reiniciar() } label: { Image(systemName: "backward.end.fill") }
                        .help("Reiniciar capítulo")
                    Button { modelo.voltar() } label: { Image(systemName: "backward.frame.fill") }
                        .help("Quadro anterior (←)")
                    Button { modelo.alternarReproducao() } label: {
                        Image(systemName: modelo.tocando ? "pause.fill" : "play.fill")
                            .frame(width: 22)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Paleta.cor(Paleta.principal))
                    .help("Reproduzir / pausar (espaço)")
                    Button { modelo.avancar() } label: { Image(systemName: "forward.frame.fill") }
                        .help("Próximo quadro (→)")
                    Button { modelo.proximoCapitulo() } label: { Image(systemName: "forward.end.fill") }
                        .help("Próximo capítulo (⌘↓)")
                        .disabled(modelo.capitulo == Capitulo.allCases.last)
                }
                .buttonStyle(.glass)
                .controlSize(.large)

                HStack(spacing: 12) {
                    Text("\(min(modelo.indice + 1, modelo.quadros.count)) / \(modelo.quadros.count)")
                        .font(.callout.monospacedDigit())
                        .frame(minWidth: 56)
                    Slider(
                        value: Binding(
                            get: { Double(modelo.indice) },
                            set: {
                                let i = Int($0.rounded())
                                if i != modelo.indice { modelo.pausar(); modelo.irPara(i) }
                            }
                        ),
                        in: 0...Double(max(modelo.quadros.count - 1, 1))
                    )
                    .frame(minWidth: 200)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .glassEffect(.regular, in: .capsule)

                HStack(spacing: 8) {
                    Image(systemName: "tortoise.fill").foregroundStyle(.secondary)
                    Slider(value: $modelo.velocidade, in: 0.25...3)
                        .frame(width: 120)
                    Image(systemName: "hare.fill").foregroundStyle(.secondary)
                    Text("\(modelo.velocidade, specifier: "%.2g")×")
                        .font(.callout.monospacedDigit())
                        .frame(width: 40)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .glassEffect(.regular, in: .capsule)
            }
        }
    }
}

// MARK: - Tabela de resultados

struct TabelaResultados: View {
    let roteiro: Roteiro

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Comparação · \(roteiro.grafo.nome)").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 8) {
                GridRow {
                    Text("Método"); Text("Custo"); Text("Tempo"); Text("Observação")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                Divider().gridCellUnsizedAxes(.horizontal)
                ForEach(roteiro.tabela) { l in
                    GridRow {
                        HStack(spacing: 6) {
                            if l.otimo { Image(systemName: "checkmark.seal.fill").foregroundStyle(Paleta.cor(Paleta.arvore)) }
                            Text(l.metodo).fontWeight(l.otimo ? .semibold : .regular)
                        }
                        Text(l.custo).monospacedDigit().fontWeight(.bold)
                            .foregroundStyle(l.custo == "travou" ? Paleta.cor(Paleta.proibido) : .primary)
                        Text(l.tempo).monospacedDigit()
                        Text(l.observacao).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: 720, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
    }
}

// MARK: - Matriz de compatibilidade

struct MatrizView: View {
    let roteiro: Roteiro
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let g = roteiro.grafo
        let m = g.adjacencia
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Matriz de compatibilidade · \(g.nome)").font(.title2.bold())
                    Text("Custo de colocar uma peça logo após a outra. ∞ = incompatíveis: o Held-Karp nunca usa essa ligação.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Fechar") { dismiss() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.cancelAction)
            }
            ScrollView([.horizontal, .vertical]) {
                Grid(horizontalSpacing: 2, verticalSpacing: 2) {
                    GridRow {
                        Text("").frame(width: 34)
                        ForEach(0..<g.n, id: \.self) { j in
                            Text("\(j + 1)").font(.caption.bold()).frame(width: 38)
                        }
                    }
                    ForEach(0..<g.n, id: \.self) { i in
                        GridRow {
                            Text("\(i + 1)").font(.caption.bold()).frame(width: 34)
                            ForEach(0..<g.n, id: \.self) { j in
                                celula(i, j, m[i][j], direto: g.existeAresta(i, j))
                            }
                        }
                    }
                }
                .padding(4)
            }
        }
        .padding(24)
        .frame(minWidth: 520, idealWidth: g.n > 10 ? 860 : 520, minHeight: 360, idealHeight: g.n > 10 ? 780 : 380)
    }

    @ViewBuilder
    private func celula(_ i: Int, _ j: Int, _ v: Int, direto: Bool) -> some View {
        let texto = i == j ? "—" : (direto ? "\(v)" : "∞")
        let cor: Color = i == j ? .secondary : (direto ? .primary : Paleta.cor(Paleta.proibido))
        Text(texto)
            .font(.system(size: 12, weight: direto ? .regular : .bold).monospacedDigit())
            .foregroundStyle(cor)
            .frame(width: 38, height: 26)
            .background((direto || i == j) ? Color.white.opacity(0.04) : Paleta.cor(Paleta.proibido).opacity(0.12),
                        in: .rect(cornerRadius: 5))
    }
}
