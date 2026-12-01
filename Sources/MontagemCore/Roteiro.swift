import Foundation

// MARK: - Vocabulário (cada app define o seu: DNA ou documento)

public struct Vocabulario: Sendable {
    /// "fragmento" / "tira"
    public let peca: String
    public let pecas: String
    public let feminino: Bool
    /// "o genoma" / "a página"
    public let produto: String
    /// O que o peso de uma aresta significa.
    public let significadoCusto: String
    /// O que significa a ausência de aresta.
    public let significadoIncompativel: String
    /// Por que a sequência começa na peça 1.
    public let motivoInicio: String
    /// Verbo da reconstrução: "montar o genoma" / "restaurar a página"
    public let objetivo: String

    public init(peca: String, pecas: String, feminino: Bool, produto: String, significadoCusto: String,
                significadoIncompativel: String, motivoInicio: String, objetivo: String) {
        self.peca = peca
        self.pecas = pecas
        self.feminino = feminino
        self.produto = produto
        self.significadoCusto = significadoCusto
        self.significadoIncompativel = significadoIncompativel
        self.motivoInicio = motivoInicio
        self.objetivo = objetivo
    }

    public var Peca: String { peca.prefix(1).uppercased() + String(peca.dropFirst()) }
    public var Pecas: String { pecas.prefix(1).uppercased() + String(pecas.dropFirst()) }
    public var o: String { feminino ? "a" : "o" }
    public var O: String { feminino ? "A" : "O" }
    public var um: String { feminino ? "uma" : "um" }
    public var nenhum: String { feminino ? "nenhuma" : "nenhum" }
    public var duplicados: String { feminino ? "duplicadas" : "duplicados" }
    public func nome(_ v: Int) -> String { "\(Peca) \(v + 1)" }
    public func seq(_ r: [Int]) -> String { r.map { String($0 + 1) }.joined(separator: " → ") }
}

// MARK: - Capítulos

public enum Capitulo: Int, CaseIterable, Identifiable, Sendable {
    case forcaBruta, retrocesso, compatibilidade, heldKarp, resultados

    public var id: Int { rawValue }

    public var titulo: String {
        switch self {
        case .forcaBruta: "Força Bruta"
        case .retrocesso: "Guloso com Retrocesso"
        case .compatibilidade: "Por que não Dijkstra?"
        case .heldKarp: "Held-Karp"
        case .resultados: "Resultados"
        }
    }

    public var subtitulo: String {
        switch self {
        case .forcaBruta: "Testar todas as sequências"
        case .retrocesso: "Backtracking · Lehmer, anos 1950"
        case .compatibilidade: "Cada peça só pode aparecer uma vez"
        case .heldKarp: "Programação dinâmica exata · 1962"
        case .resultados: "Comparação final"
        }
    }

    public var simbolo: String {
        switch self {
        case .forcaBruta: "hammer.fill"
        case .retrocesso: "arrow.uturn.backward.circle.fill"
        case .compatibilidade: "exclamationmark.triangle.fill"
        case .heldKarp: "square.grid.3x3.topleft.filled"
        case .resultados: "chart.bar.xaxis"
        }
    }
}

// MARK: - Roteiro: roda os algoritmos e monta os quadros

public struct Roteiro: Sendable {
    public let grafo: Grafo
    public let voc: Vocabulario
    public let forcaBrutaCompleta: ResultadoForcaBruta?
    public let estimativa: EstimativaForcaBruta?
    public let retrocesso: ResultadoRetrocesso
    public let dijkstraOrigem: ResultadoDijkstra
    public let heldKarp: ResultadoHeldKarp

    public static func calcular(_ g: Grafo, vocabulario: Vocabulario, segundosForcaBruta: Double = 2.0) -> Roteiro {
        let pequeno = g.n <= 10
        return Roteiro(
            grafo: g,
            voc: vocabulario,
            forcaBrutaCompleta: pequeno ? forcaBruta(g) : nil,
            estimativa: pequeno ? nil : estimarForcaBruta(g, segundos: segundosForcaBruta),
            retrocesso: gulosoComRetrocesso(custo: g.adjacencia),
            dijkstraOrigem: dijkstra(g, origem: 0),
            heldKarp: MontagemCore.heldKarp(custo: g.adjacencia)
        )
    }

    var n: Int { grafo.n }

    /// Ordem verdadeira das peças (a sequência ótima).
    public var ordemCorreta: [Int] { heldKarp.rota }

    public func quadros(_ c: Capitulo) -> [Quadro] {
        switch c {
        case .forcaBruta: quadrosForcaBruta()
        case .retrocesso: quadrosRetrocesso()
        case .compatibilidade: quadrosCompatibilidade()
        case .heldKarp: quadrosHeldKarp()
        case .resultados: quadrosResultados()
        }
    }

    // MARK: Força bruta

    func quadrosForcaBruta() -> [Quadro] {
        if let fb = forcaBrutaCompleta { return quadrosForcaBrutaPequeno(fb) }
        if let est = estimativa { return quadrosForcaBrutaGrande(est) }
        return []
    }

    func quadrosForcaBrutaPequeno(_ fb: ResultadoForcaBruta) -> [Quadro] {
        var qs: [Quadro] = []
        var intro = Quadro(titulo: "Testar tudo",
                           narracao: "Queremos \(voc.objetivo) a partir de \(n) \(voc.pecas). \(voc.motivoInicio) Cada aresta liga duas \(voc.pecas) compatíveis; o peso é \(voc.significadoCusto). Testamos as \(fb.testadas.count) sequências possíveis.")
        intro.mostrarProibidos = true
        intro.metricas = [Metrica("Sequências", "\(fb.testadas.count)"), Metrica("Fórmula", "(n − 1)!")]
        intro.duracao = 5
        qs.append(intro)

        var melhor: (rota: [Int], custo: Int)? = nil
        var validas = 0
        for (i, t) in fb.testadas.enumerated() {
            var q = Quadro(titulo: "Sequência \(i + 1) de \(fb.testadas.count)", narracao: "")
            q.rotaPrincipal = t.rota
            q.nosVisitados = Set(t.rota)
            q.apontarPara = nil
            if let c = t.custo {
                validas += 1
                let novo = melhor == nil || c < melhor!.custo
                if novo { melhor = (t.rota, c) }
                q.narracao = "\(voc.seq(t.rota)) · custo \(c)" + (novo ? " · nova melhor!" : "")
                q.percorrerRota = true
            } else if let p = t.ligacaoIncompativel {
                q.narracao = "\(voc.seq(t.rota)) · inválida: \(voc.pecas) \(p.a + 1) e \(p.b + 1) não se encaixam"
            }
            if let m = melhor, m.rota != t.rota { q.rotaComparacao = m.rota }
            q.metricas = [Metrica("Testadas", "\(i + 1)/\(fb.testadas.count)"),
                          Metrica("Válidas", "\(validas)"),
                          Metrica("Melhor até agora", melhor.map { "\($0.custo)" } ?? "—", destaque: true)]
            q.duracao = 0.9
            qs.append(q)
        }

        var fim = Quadro(titulo: "Ótimo garantido",
                         narracao: "Melhor sequência: \(voc.seq(fb.melhorRota)), custo \(fb.melhorCusto). Com \(n) \(voc.pecas) é instantâneo; o problema é o crescimento fatorial.")
        fim.rotaPrincipal = fb.melhorRota
        fim.percorrerRota = true
        fim.montarAoFinal = true
        fim.nosVisitados = Set(0..<n)
        fim.metricas = [Metrica("Custo ótimo", "\(fb.melhorCusto)", destaque: true),
                        Metrica("Válidas", "\(validas) de \(fb.testadas.count)"),
                        Metrica("Tempo", Fmt.ms(fb.tempoMs))]
        fim.duracao = 4
        qs.append(fim)
        return qs
    }

    func quadrosForcaBrutaGrande(_ e: EstimativaForcaBruta) -> [Quadro] {
        var q1 = Quadro(titulo: "E com \(n) \(voc.pecas)?",
                        narracao: "Mesmo método: \(voc.motivoInicio) Sobram \(n - 1)! sequências para testar. Pares sem aresta: \(voc.significadoIncompativel).")
        q1.mostrarProibidos = true
        q1.metricas = [Metrica("Sequências", Fmt.grande(e.rotasTotais), destaque: true),
                       Metrica("Por extenso", Fmt.num(e.rotasTotais))]
        q1.duracao = 4

        var q2 = Quadro(titulo: "Medição real neste Mac",
                        narracao: "Rodamos a força bruta de verdade por \(Fmt.num(e.segundosMedidos, casas: 1)) s: \(Fmt.int(e.rotasAvaliadas)) sequências avaliadas, apenas \(Fmt.num(e.fracaoConcluida * 100, casas: 8))% do total.")
        if let c = e.custoMelhorParcial, !e.melhorParcial.isEmpty {
            q2.rotaPrincipal = e.melhorParcial
            q2.percorrerRota = true
            q2.narracao += " A melhor válida até ali custa \(c)."
        } else {
            q2.narracao += " Nenhuma delas era válida: todas ligavam \(voc.pecas) incompatíveis."
        }
        q2.metricas = [Metrica("Sequências/s", Fmt.grande(e.rotasPorSegundo)),
                       Metrica("Concluído", "\(Fmt.num(e.fracaoConcluida * 100, casas: 8))%")]
        q2.duracao = 5

        let tempo = Fmt.duracao(e.segundosEstimados)
        var q3 = Quadro(titulo: "Extrapolação",
                        narracao: "Nesse ritmo, testar todas levaria cerca de \(tempo). Casos reais têm centenas ou milhares de \(voc.pecas). Força bruta está descartada.")
        q3.metricas = [Metrica("Tempo estimado", tempo, destaque: true)]
        q3.duracao = 5

        let maiores = [20, 25, 30]
        var q4 = Quadro(titulo: "E se houver mais \(voc.pecas)?",
                        narracao: "Com o mesmo computador: "
                            + maiores.map { "\($0) \(voc.pecas) → \(Fmt.duracao(fatorial($0 - 1) / e.rotasPorSegundo))" }.joined(separator: " · ")
                            + ".")
        q4.metricas = maiores.map { Metrica("\($0) \(voc.pecas)", Fmt.duracao(fatorial($0 - 1) / e.rotasPorSegundo), destaque: $0 == 25) }
        q4.duracao = 5
        return [q1, q2, q3, q4]
    }

    // MARK: Guloso com retrocesso (backtracking)

    func quadrosRetrocesso() -> [Quadro] {
        let r = retrocesso
        var qs: [Quadro] = []
        var intro = Quadro(titulo: "Gulosa, mas sem travar",
                           narracao: "A regra gulosa (sempre o encaixe mais barato) trava quando sobram \(voc.pecas) sem par. A busca com retrocesso, ideia batizada de \"backtrack\" por D. H. Lehmer nos anos 1950 e formalizada por Walker (1960), resolve isso: quando trava, desfaz o último encaixe e tenta a próxima opção.")
        intro.duracao = 5
        qs.append(intro)

        for p in r.passos {
            var q = Quadro(titulo: "", narracao: "")
            q.rotaPrincipal = p.caminho
            q.nosVisitados = Set(p.caminho)
            q.apontarPara = p.caminho.last
            switch p.tipo {
            case .avanco:
                let pos = (p.candidatos.firstIndex(of: p.peca) ?? 0) + 1
                q.titulo = "Avança"
                q.noAtual = p.peca
                q.nosCandidatos = Set(p.candidatos).subtracting(p.caminho)
                q.arestasCandidatas = Set(p.candidatos.filter { !p.caminho.contains($0) }.map { Aresta(p.anterior, $0) })
                q.narracao = "Depois d\(voc.o) \(voc.peca) \(p.anterior + 1), encaixa \(voc.o) \(p.peca + 1) (custo \(grafo.adjacencia[p.anterior][p.peca]))"
                    + (pos == 1 ? ": a opção mais barata." : ": a \(pos)ª opção, porque as mais baratas já falharam.")
                q.duracao = 0.45
            case .becoSemSaida:
                q.titulo = "Beco sem saída"
                q.noTravado = p.peca
                q.narracao = "\(voc.O) \(voc.peca) \(p.peca + 1) não se encaixa com \(voc.nenhum) d\(voc.o)s \(voc.pecas) restantes. Retrocede para \(voc.o) \(p.anterior + 1)."
                q.rotaComparacao = p.caminho + [p.peca]
                q.duracao = 0.7
            case .retrocesso:
                q.titulo = "Retrocede"
                q.noTravado = p.peca
                q.narracao = "Todas as continuações a partir d\(voc.o) \(voc.peca) \(p.peca + 1) falharam. Retira \(voc.o) \(p.peca + 1) e volta para \(voc.o) \(p.anterior + 1)."
                q.duracao = 0.5
            }
            q.metricas = [Metrica("Tentativas", "\(qs.count)"),
                          Metrica("Na sequência", "\(p.caminho.count)/\(n)"),
                          Metrica("Custo parcial", "\(p.custoAcumulado)", destaque: true)]
            qs.append(q)
        }

        var fim: Quadro
        if let c = r.custo {
            fim = Quadro(titulo: "Primeira sequência completa",
                         narracao: "Encontrou uma sequência válida com custo \(c), depois de \(r.tentativas) encaixes e \(r.retrocessos) retrocessos. Mas é a primeira que funcionou, não a melhor: nada garante o ótimo.")
            fim.percorrerRota = true
            fim.metricas = [Metrica("Custo", "\(c)", destaque: true),
                            Metrica("Retrocessos", "\(r.retrocessos)"),
                            Metrica("Tempo", Fmt.ms(r.tempoMs))]
        } else {
            fim = Quadro(titulo: "Sem solução", narracao: "Não existe sequência que use tod\(voc.o)s \(voc.o)s \(voc.pecas).")
        }
        fim.rotaPrincipal = r.rota
        fim.nosVisitados = Set(r.rota)
        fim.duracao = 5
        qs.append(fim)
        return qs
    }

    // MARK: Por que não Dijkstra?

    func quadrosCompatibilidade() -> [Quadro] {
        let d = dijkstraOrigem
        let pares = n * (n - 1) / 2
        let incompativeis = grafo.paresProibidos.count
        var qs: [Quadro] = []

        var intro = Quadro(titulo: "Pares incompatíveis",
                           narracao: "Dos \(pares) pares possíveis, \(incompativeis) não têm aresta: \(voc.significadoIncompativel). No telescópio, o Dijkstra contornava giros proibidos passando por posições intermediárias. Funciona aqui?")
        intro.mostrarProibidos = true
        intro.metricas = [Metrica("Compatíveis", "\(grafo.arestas.count)"), Metrica("Incompatíveis", "\(incompativeis)", destaque: true)]
        intro.duracao = 5
        qs.append(intro)

        let exemplos = (1..<n).filter { !grafo.existeAresta(0, $0) && d.distancias[$0] < INF }
            .sorted { d.caminho(ate: $0).count > d.caminho(ate: $1).count }
            .prefix(2)
        for alvo in exemplos {
            let c = d.caminho(ate: alvo)
            let meio = Array(c.dropFirst().dropLast())
            var q = Quadro(titulo: "Atalho 1 → \(alvo + 1)?",
                           narracao: "O Dijkstra ligaria \(voc.o) \(voc.peca) 1 ao \(alvo + 1) passando por \(meio.map { String($0 + 1) }.joined(separator: ", ")). Mas cada \(voc.peca) existe uma única vez: na sequência final \(voc.produto) teria trechos \(voc.duplicados).")
            q.rotaPrincipal = c
            q.percorrerRota = true
            q.nosCandidatos = Set(meio)
            q.nosVisitados = Set([0, alvo])
            q.metricas = [Metrica("\(voc.Pecas) repetid\(voc.o)s", "\(meio.count)", destaque: true)]
            q.duracao = 5
            qs.append(q)
        }

        var fim = Quadro(titulo: "Conclusão",
                         narracao: "Usamos a matriz de compatibilidade como ela é: ligação incompatível = custo infinito. O Held-Karp simplesmente ignora essas transições e nenhum\(voc.feminino ? "a" : "") \(voc.peca) se repete.")
        fim.mostrarProibidos = true
        fim.nosVisitados = Set(0..<n)
        fim.duracao = 5
        qs.append(fim)
        return qs
    }

    // MARK: Held-Karp

    func quadrosHeldKarp() -> [Quadro] {
        let hk = heldKarp
        var qs: [Quadro] = []
        var intro = Quadro(titulo: "Reaproveitar subproblemas",
                           narracao: "C(S, j) = menor custo de uma sequência que começa n\(voc.o) \(voc.peca) 1, usa exatamente \(voc.o)s \(voc.pecas) de S e termina em j. C(S, j) = min C(S − {j}, k) + d(k, j), só para k compatível com j. Cada subproblema é calculado uma vez.")
        intro.metricas = [Metrica("Estados", Fmt.int(hk.estadosCalculados)), Metrica("Complexidade", "O(n² · 2ⁿ)")]
        intro.duracao = 5
        qs.append(intro)

        var acumulado = 0
        for c in hk.camadas where !c.melhorParcial.isEmpty {
            acumulado += c.estados
            var q = Quadro(titulo: "Camada |S| = \(c.tamanho)",
                           narracao: "\(Fmt.int(c.estados)) estados com \(c.tamanho) \(voc.peca)(s) após a primeira. Melhor sequência parcial: \(voc.seq(c.melhorParcial)), custo \(c.custoParcial).")
            q.rotaPrincipal = c.melhorParcial
            q.nosVisitados = Set(c.melhorParcial)
            q.noAtual = c.melhorParcial.last
            q.apontarPara = c.melhorParcial.last
            q.metricas = [Metrica("Estados acumulados", Fmt.int(acumulado)),
                          Metrica("Melhor parcial", "\(c.custoParcial)", destaque: true)]
            q.duracao = 1.2
            qs.append(q)
        }

        var fim = Quadro(titulo: "Sequência ótima",
                         narracao: "\(voc.seq(hk.rota)), custo mínimo \(hk.custo). É a ordem que permite \(voc.objetivo).")
        fim.rotaPrincipal = hk.rota
        fim.percorrerRota = true
        fim.montarAoFinal = true
        fim.nosVisitados = Set(0..<n)
        fim.metricas = [Metrica("Custo ótimo", "\(hk.custo)", destaque: true),
                        Metrica("Tempo", Fmt.ms(hk.tempoMs)),
                        Metrica("Estados", Fmt.int(hk.estadosCalculados))]
        fim.duracao = 8
        qs.append(fim)
        return qs
    }

    // MARK: Resultados

    public struct LinhaResultado: Identifiable, Sendable {
        public let id = UUID()
        public let metodo: String
        public let custo: String
        public let tempo: String
        public let observacao: String
        public let otimo: Bool
    }

    public var tabela: [LinhaResultado] {
        var linhas: [LinhaResultado] = []
        if let fb = forcaBrutaCompleta {
            linhas.append(.init(metodo: "Força bruta", custo: "\(fb.melhorCusto)", tempo: Fmt.ms(fb.tempoMs),
                                observacao: "\(fb.testadas.count) sequências testadas", otimo: true))
        } else if let e = estimativa {
            linhas.append(.init(metodo: "Força bruta", custo: "—", tempo: "≈ \(Fmt.duracao(e.segundosEstimados))",
                                observacao: "estimado a partir de \(Fmt.grande(Double(e.rotasAvaliadas))) sequências medidas", otimo: false))
        }
        let r = retrocesso
        let obs: String
        if let c = r.custo {
            let pct = Double(c - heldKarp.custo) / Double(heldKarp.custo) * 100
            obs = (pct < 0.05 ? "acertou o ótimo (sem garantia)" : "+\(Fmt.num(pct, casas: 1))% acima do ótimo") + " · \(r.retrocessos) retrocessos"
        } else {
            obs = "não existe sequência completa"
        }
        linhas.append(.init(metodo: "Guloso com retrocesso", custo: r.custo.map { "\($0)" } ?? "—",
                            tempo: Fmt.ms(r.tempoMs), observacao: obs, otimo: false))
        linhas.append(.init(metodo: "Held-Karp", custo: "\(heldKarp.custo)", tempo: Fmt.ms(heldKarp.tempoMs),
                            observacao: "ótimo exato · \(Fmt.int(heldKarp.estadosCalculados)) estados", otimo: true))
        return linhas
    }

    func quadrosResultados() -> [Quadro] {
        var qs: [Quadro] = []
        var q = Quadro(titulo: "Heurística × ótimo", narracao: "")
        q.rotaPrincipal = heldKarp.rota
        q.rotaComparacao = retrocesso.rota
        q.nosVisitados = Set(0..<n)
        if let c = retrocesso.custo {
            q.narracao = "A busca com retrocesso (laranja) parou na primeira sequência válida, com custo \(c). O Held-Karp (azul) garante \(heldKarp.custo)."
            q.metricas = [Metrica("Retrocesso", "\(c)"), Metrica("Held-Karp", "\(heldKarp.custo)", destaque: true)]
        } else {
            q.narracao = "Não há sequência completa neste grafo."
        }
        q.duracao = 6
        qs.append(q)

        var fim = Quadro(titulo: "Solução proposta",
                         narracao: "Held-Karp sobre a matriz de compatibilidade: a sequência exata em milissegundos, sem repetir \(voc.pecas), onde a força bruta é inviável.")
        fim.rotaPrincipal = heldKarp.rota
        fim.percorrerRota = true
        fim.montarAoFinal = true
        fim.nosVisitados = Set(0..<n)
        fim.metricas = [Metrica("Custo ótimo", "\(heldKarp.custo)", destaque: true),
                        Metrica("Tempo", Fmt.ms(heldKarp.tempoMs))]
        fim.duracao = 8
        qs.append(fim)
        return qs
    }
}
