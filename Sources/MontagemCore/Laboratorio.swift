import Foundation

// MARK: - Laboratório: cada algoritmo executado isoladamente, com métricas e ranking

public enum AlgoritmoID: String, CaseIterable, Identifiable, Sendable {
    case forcaBruta, retrocesso, heldKarp

    public var id: String { rawValue }

    public var nome: String {
        switch self {
        case .forcaBruta: "Força bruta"
        case .retrocesso: "Guloso com retrocesso"
        case .heldKarp: "Held-Karp"
        }
    }

    public var complexidade: String {
        switch self {
        case .forcaBruta: "O(n!)"
        case .retrocesso: "O(n!) no pior caso"
        case .heldKarp: "O(n² · 2ⁿ)"
        }
    }

    public var simbolo: String {
        switch self {
        case .forcaBruta: "hammer.fill"
        case .retrocesso: "arrow.uturn.backward.circle.fill"
        case .heldKarp: "square.grid.3x3.topleft.filled"
        }
    }
}

/// Uma sequência (completa ou parcial) que o algoritmo analisou, para a animação "piscando".
public struct RotaAnalisada: Sendable {
    public enum Tipo: Sendable { case testando, novoMelhor, invalida, parcial }
    public let rota: [Int]
    public let custo: Int?
    public let tipo: Tipo
    public let candidatas: [Aresta]
    public let legenda: String
}

public struct Execucao: Identifiable, Sendable {
    public let id = UUID()
    public let algoritmo: AlgoritmoID
    /// nil = não encontrou sequência válida.
    public let custo: Int?
    public let rota: [Int]
    public let tempoMs: Double
    public let operacoes: Double
    public let rotuloOperacoes: String
    /// Falso quando a execução foi interrompida pelo limite de tempo.
    public let completa: Bool
    /// Exato = garante o ótimo quando completa.
    public let exato: Bool
    public let travouEm: Int?
    public let observacao: String
    public let analisadas: [RotaAnalisada]

    public var valida: Bool { custo != nil }

    public func gap(em referencia: Int?) -> Double? {
        guard let c = custo, let r = referencia, r > 0 else { return nil }
        return Double(c - r) / Double(r) * 100
    }

    /// Animação didática: pisca as sequências analisadas e termina na sequência encontrada.
    public func quadros() -> [Quadro] {
        var qs: [Quadro] = []
        var melhor: [Int] = []
        for (i, a) in analisadas.enumerated() {
            let titulo = completa
                ? "\(algoritmo.nome) · analisando \(i + 1)/\(analisadas.count)"
                : "\(algoritmo.nome) · amostra \(i + 1) de \(analisadas.count) (de \(Fmt.grande(operacoes)) \(rotuloOperacoes))"
            var q = Quadro(titulo: titulo, narracao: a.legenda)
            q.rotaPrincipal = a.rota
            q.arestasCandidatas = Set(a.candidatas)
            q.nosCandidatos = Set(a.candidatas.flatMap { [$0.a, $0.b] }).subtracting(a.rota)
            q.nosVisitados = Set(a.rota)
            if a.tipo == .novoMelhor { melhor = a.rota }
            if a.tipo == .invalida { q.noTravado = a.rota.last }
            if !melhor.isEmpty && melhor != a.rota { q.rotaComparacao = melhor }
            if a.tipo == .parcial {
                q.noAtual = a.rota.last
                q.apontarPara = a.rota.last
            } else {
                q.apontarPara = nil
            }
            switch a.tipo {
            case .novoMelhor: q.duracao = 0.7
            case .parcial: q.duracao = 0.55
            case .testando, .invalida: q.duracao = 0.22
            }
            qs.append(q)
        }
        qs.append(quadro())
        return qs
    }

    public func quadro() -> Quadro {
        var q = Quadro(titulo: algoritmo.nome, narracao: observacao)
        q.rotaPrincipal = rota
        q.nosVisitados = Set(rota)
        q.percorrerRota = rota.count > 1
        q.montarAoFinal = valida
        q.noTravado = travouEm
        q.apontarPara = travouEm ?? rota.first ?? 0
        q.duracao = 6
        return q
    }
}

/// Executa um algoritmo do zero e mede o tempo.
public func executar(_ a: AlgoritmoID, em g: Grafo, vocabulario voc: Vocabulario, limiteSegundos: Double = 5) -> Execucao {
    switch a {
    case .forcaBruta:
        if g.n <= 10 {
            let fb = forcaBruta(g)
            let validas = fb.testadas.filter { $0.custo != nil }.count
            var analisadas: [RotaAnalisada] = []
            var melhorAteAgora = INF
            for (i, t) in fb.testadas.enumerated() {
                if let c = t.custo {
                    let melhorou = c < melhorAteAgora
                    melhorAteAgora = min(melhorAteAgora, c)
                    analisadas.append(RotaAnalisada(rota: t.rota, custo: c, tipo: melhorou ? .novoMelhor : .testando, candidatas: [],
                                                    legenda: "Sequência \(i + 1)/\(fb.testadas.count): \(voc.seq(t.rota)) · custo \(c)" + (melhorou ? " · nova melhor!" : "")))
                } else {
                    let p = t.ligacaoIncompativel.map { " (\($0.a + 1) e \($0.b + 1) não se encaixam)" } ?? ""
                    analisadas.append(RotaAnalisada(rota: t.rota, custo: nil, tipo: .invalida, candidatas: [],
                                                    legenda: "Sequência \(i + 1)/\(fb.testadas.count): \(voc.seq(t.rota)) · inválida\(p)"))
                }
            }
            return Execucao(algoritmo: a, custo: fb.melhorCusto, rota: fb.melhorRota,
                            tempoMs: fb.tempoMs, operacoes: Double(fb.testadas.count), rotuloOperacoes: "sequências testadas",
                            completa: true, exato: true, travouEm: nil,
                            observacao: "Testou as \(fb.testadas.count) sequências (\(validas) válidas). Ótimo garantido.",
                            analisadas: analisadas)
        }
        // Problema grande: a força bruta é medida de verdade, mas não tem como terminar.
        // O resultado é tratado como falha (sem sequência), com a estimativa de quanto levaria.
        let e = estimarForcaBruta(g, segundos: limiteSegundos)
        return Execucao(algoritmo: a, custo: nil, rota: [],
                        tempoMs: e.segundosMedidos * 1000, operacoes: Double(e.rotasAvaliadas), rotuloOperacoes: "sequências testadas",
                        completa: false, exato: true, travouEm: nil,
                        observacao: "\(Fmt.grande(Double(e.rotasAvaliadas))) sequências em \(Fmt.num(e.segundosMedidos, casas: 1)) s cobriram só \(Fmt.num(e.fracaoConcluida * 100, casas: 6))% das \(Fmt.grande(e.rotasTotais)) possíveis. Terminar levaria ≈ \(Fmt.duracao(e.segundosEstimados)).",
                        analisadas: [])

    case .retrocesso:
        let r = gulosoComRetrocesso(custo: g.adjacencia)
        var analisadas: [RotaAnalisada] = []
        for p in r.passos {
            switch p.tipo {
            case .avanco:
                analisadas.append(RotaAnalisada(rota: p.caminho, custo: p.custoAcumulado, tipo: .parcial,
                                                candidatas: p.candidatos.filter { !p.caminho.contains($0) }.map { Aresta(p.anterior, $0) },
                                                legenda: "Encaixa \(voc.o) \(p.peca + 1) depois d\(voc.o) \(p.anterior + 1) · custo parcial \(p.custoAcumulado)"))
            case .becoSemSaida, .retrocesso:
                analisadas.append(RotaAnalisada(rota: p.caminho + [p.peca], custo: nil, tipo: .invalida, candidatas: [],
                                                legenda: (p.tipo == .becoSemSaida ? "Beco sem saída n\(voc.o) \(p.peca + 1)" : "Opções esgotadas n\(voc.o) \(p.peca + 1)")
                                                    + ": retrocede para \(voc.o) \(p.anterior + 1)"))
            }
        }
        if analisadas.count > 120 {
            let passo = Double(analisadas.count) / 120
            analisadas = (0..<120).map { analisadas[min(analisadas.count - 1, Int(Double($0) * passo))] }
        }
        let obs = r.custo.map { _ in "Primeira sequência válida, após \(r.tentativas) encaixes e \(r.retrocessos) retrocessos. Sem garantia de ótimo." }
            ?? "Não existe sequência completa."
        return Execucao(algoritmo: a, custo: r.custo, rota: r.rota,
                        tempoMs: r.tempoMs, operacoes: Double(r.tentativas), rotuloOperacoes: "encaixes testados",
                        completa: true, exato: false, travouEm: nil, observacao: obs, analisadas: analisadas)

    case .heldKarp:
        let hk = heldKarp(custo: g.adjacencia)
        var analisadas: [RotaAnalisada] = []
        for c in hk.camadas {
            for ex in c.exemplos {
                analisadas.append(RotaAnalisada(rota: ex.rota, custo: ex.custo, tipo: .testando, candidatas: [],
                                                legenda: "|S| = \(c.tamanho): estado (S, \(ex.rota.last.map { $0 + 1 } ?? 0)) = \(voc.seq(ex.rota)) · custo \(ex.custo ?? 0)"))
            }
            if !c.melhorParcial.isEmpty {
                analisadas.append(RotaAnalisada(rota: c.melhorParcial, custo: c.custoParcial, tipo: .parcial, candidatas: [],
                                                legenda: "|S| = \(c.tamanho): \(Fmt.int(c.estados)) estados. Melhor sequência parcial custa \(c.custoParcial)."))
            }
        }
        let valida = !hk.rota.isEmpty
        return Execucao(algoritmo: a, custo: valida ? hk.custo : nil, rota: hk.rota,
                        tempoMs: hk.tempoMs, operacoes: Double(hk.estadosCalculados), rotuloOperacoes: "estados (S, j)",
                        completa: true, exato: true, travouEm: nil,
                        observacao: valida ? "Programação dinâmica em \(Fmt.ms(hk.tempoMs)). Ótimo garantido, sem repetir \(voc.pecas)."
                                           : "Não existe sequência que use tod\(voc.o)s \(voc.o)s \(voc.pecas).",
                        analisadas: analisadas)
    }
}

/// Reduz as amostras da força bruta: as primeiras, as últimas melhorias e amostras espaçadas.
func amostrarForcaBruta(_ amostras: [AmostraRota], limite: Int, voc: Vocabulario) -> [RotaAnalisada] {
    var indices = Set(0..<min(12, amostras.count))
    let resto = Array(min(12, amostras.count)..<amostras.count)
    indices.formUnion(resto.filter { amostras[$0].melhorou }.suffix(20))
    let outros = resto.filter { !amostras[$0].melhorou }
    let vagas = max(0, limite - indices.count)
    if vagas > 0 && !outros.isEmpty {
        let passo = max(1, outros.count / vagas)
        indices.formUnion(stride(from: 0, to: outros.count, by: passo).prefix(vagas).map { outros[$0] })
    }
    var melhor = INF
    return indices.sorted().map { i in
        let a = amostras[i]
        guard let c = a.custo else {
            return RotaAnalisada(rota: a.rota, custo: nil, tipo: .invalida, candidatas: [],
                                 legenda: "\(voc.seq(a.rota)) · inválida (\(voc.pecas) incompatíveis)")
        }
        let melhorou = c < melhor
        melhor = min(melhor, c)
        return RotaAnalisada(rota: a.rota, custo: c, tipo: melhorou ? .novoMelhor : .testando, candidatas: [],
                             legenda: "\(voc.seq(a.rota)) · custo \(c)" + (melhorou ? " · nova melhor!" : ""))
    }
}

/// Ranking: válidas primeiro, menor custo, execução completa, menor tempo.
public func ranking(_ execucoes: [Execucao]) -> [Execucao] {
    execucoes.sorted { x, y in
        if x.valida != y.valida { return x.valida }
        if let cx = x.custo, let cy = y.custo, cx != cy { return cx < cy }
        if x.completa != y.completa { return x.completa }
        return x.tempoMs < y.tempoMs
    }
}
