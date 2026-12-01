import Foundation

// Todos os algoritmos aqui resolvem o CAMINHO Hamiltoniano de menor custo que começa na peça 1:
// cada peça aparece exatamente uma vez, só se ligam peças compatíveis (com aresta) e não há volta ao início.

// MARK: - Utilidades

public func milissegundos(_ d: Duration) -> Double {
    let c = d.components
    return Double(c.seconds) * 1000 + Double(c.attoseconds) / 1e15
}

/// n! como Double (cresce rápido demais para Int a partir de 21!).
public func fatorial(_ n: Int) -> Double {
    n <= 1 ? 1 : (2...n).reduce(1.0) { $0 * Double($1) }
}

/// Peças na posição correta (comparando a sequência com a ordem verdadeira).
public func acertos(_ sequencia: [Int], ordem: [Int]) -> Int {
    zip(sequencia, ordem).filter { $0 == $1 }.count
}

// MARK: - Dijkstra (usado só para mostrar por que ele NÃO serve neste problema)

public struct ResultadoDijkstra: Sendable {
    public let origem: Int
    public let distancias: [Int]
    public let predecessores: [Int]

    public func caminho(ate destino: Int) -> [Int] {
        guard distancias[destino] < INF else { return [] }
        var c = [destino]
        var v = destino
        while v != origem {
            v = predecessores[v]
            c.append(v)
        }
        return c.reversed()
    }
}

public func dijkstra(_ g: Grafo, origem: Int) -> ResultadoDijkstra {
    let n = g.n
    var dist = Array(repeating: INF, count: n)
    var pred = Array(repeating: -1, count: n)
    var fixado = Array(repeating: false, count: n)
    dist[origem] = 0
    for _ in 0..<n {
        var u = -1
        for v in 0..<n where !fixado[v] && dist[v] < INF {
            if u == -1 || dist[v] < dist[u] { u = v }
        }
        if u == -1 { break }
        fixado[u] = true
        for v in g.vizinhos(de: u) where !fixado[v] {
            let nd = dist[u] + g.adjacencia[u][v]
            if nd < dist[v] {
                dist[v] = nd
                pred[v] = u
            }
        }
    }
    return ResultadoDijkstra(origem: origem, distancias: dist, predecessores: pred)
}

// MARK: - Busca gulosa com retrocesso (backtracking · Lehmer, anos 1950; Walker, 1960)

public struct PassoRetrocesso: Sendable {
    public enum Tipo: Sendable { case avanco, becoSemSaida, retrocesso }
    public let tipo: Tipo
    /// Sequência parcial logo após o passo.
    public let caminho: [Int]
    /// Peça encaixada (avanço) ou retirada (beco / retrocesso).
    public let peca: Int
    /// Peça de onde se tentou o encaixe.
    public let anterior: Int
    /// Opções que existiam na peça anterior, da mais barata para a mais cara.
    public let candidatos: [Int]
    public let custoAcumulado: Int
}

public struct ResultadoRetrocesso: Sendable {
    public let rota: [Int]
    /// nil = não existe sequência completa.
    public let custo: Int?
    public let tentativas: Int
    public let retrocessos: Int
    public let passos: [PassoRetrocesso]
    public let tempoMs: Double
}

/// Regra gulosa (sempre o encaixe mais barato) com retrocesso: quando trava, desfaz o último
/// encaixe e tenta a próxima opção. Sempre encontra uma sequência válida se ela existir,
/// mas a PRIMEIRA que encontra, não a melhor.
public func gulosoComRetrocesso(custo: [[Int]], origem: Int = 0, limiteTentativas: Int = 5_000_000) -> ResultadoRetrocesso {
    let n = custo.count
    var caminho = [origem]
    var usado = Array(repeating: false, count: n)
    usado[origem] = true
    var total = 0
    var tentativas = 0
    var retrocessos = 0
    var passos: [PassoRetrocesso] = []
    var achou = n == 1

    func opcoes(_ u: Int) -> [Int] {
        (0..<n).filter { !usado[$0] && custo[u][$0] < INF }
            .sorted { (custo[u][$0], $0) < (custo[u][$1], $1) }
    }
    func registrar(_ p: PassoRetrocesso) { if passos.count < 3000 { passos.append(p) } }

    let t = ContinuousClock().measure {
        var pilha: [(opcoes: [Int], proxima: Int)] = [(opcoes(origem), 0)]
        while !achou && !pilha.isEmpty && tentativas < limiteTentativas {
            let topo = pilha[pilha.count - 1]
            let atual = caminho[caminho.count - 1]
            if topo.proxima < topo.opcoes.count {
                let v = topo.opcoes[topo.proxima]
                pilha[pilha.count - 1].proxima += 1
                if usado[v] { continue }
                tentativas += 1
                total += custo[atual][v]
                caminho.append(v)
                usado[v] = true
                registrar(PassoRetrocesso(tipo: .avanco, caminho: caminho, peca: v, anterior: atual,
                                          candidatos: topo.opcoes, custoAcumulado: total))
                if caminho.count == n { achou = true; break }
                pilha.append((opcoes(v), 0))
            } else {
                // Sem opções restantes nesta peça: beco sem saída (nenhuma opção) ou opções esgotadas
                pilha.removeLast()
                if caminho.count == 1 { break }
                let v = caminho.removeLast()
                usado[v] = false
                let anterior = caminho[caminho.count - 1]
                total -= custo[anterior][v]
                retrocessos += 1
                registrar(PassoRetrocesso(tipo: topo.opcoes.isEmpty ? .becoSemSaida : .retrocesso, caminho: caminho, peca: v,
                                          anterior: anterior, candidatos: [], custoAcumulado: total))
            }
        }
    }
    return ResultadoRetrocesso(rota: achou ? caminho : [origem], custo: achou ? total : nil,
                               tentativas: tentativas, retrocessos: retrocessos,
                               passos: passos, tempoMs: milissegundos(t))
}

// MARK: - Força bruta

@discardableResult
public func proximaPermutacao(_ a: inout [Int]) -> Bool {
    guard a.count > 1 else { return false }
    var i = a.count - 2
    while i >= 0 && a[i] >= a[i + 1] { i -= 1 }
    if i < 0 { return false }
    var j = a.count - 1
    while a[j] <= a[i] { j -= 1 }
    a.swapAt(i, j)
    a[(i + 1)...].reverse()
    return true
}

public struct SequenciaTestada: Sendable {
    public let rota: [Int]
    /// nil = sequência inválida (liga duas peças incompatíveis).
    public let custo: Int?
    public let ligacaoIncompativel: Aresta?
}

public struct ResultadoForcaBruta: Sendable {
    public let testadas: [SequenciaTestada]
    public let melhorRota: [Int]
    public let melhorCusto: Int
    public let tempoMs: Double
}

/// Enumera TODAS as (n-1)! sequências que começam na peça de origem. Só para grafos pequenos.
public func forcaBruta(_ g: Grafo, origem: Int = 0) -> ResultadoForcaBruta {
    precondition(g.n <= 10, "Força bruta completa só para grafos pequenos")
    var resto = (0..<g.n).filter { $0 != origem }
    var testadas: [SequenciaTestada] = []
    var melhor = INF
    var melhorRota: [Int] = []
    let t = ContinuousClock().measure {
        repeat {
            let rota = [origem] + resto
            var total = 0
            var incompativel: Aresta? = nil
            for i in 0..<(rota.count - 1) {
                if let w = g.peso(rota[i], rota[i + 1]) {
                    total += w
                } else {
                    incompativel = Aresta(rota[i], rota[i + 1])
                    break
                }
            }
            if incompativel == nil && total < melhor {
                melhor = total
                melhorRota = rota
            }
            testadas.append(SequenciaTestada(rota: rota, custo: incompativel == nil ? total : nil, ligacaoIncompativel: incompativel))
        } while proximaPermutacao(&resto)
    }
    return ResultadoForcaBruta(testadas: testadas, melhorRota: melhorRota, melhorCusto: melhor, tempoMs: milissegundos(t))
}

/// Uma sequência avaliada por um algoritmo, guardada para a animação didática.
public struct AmostraRota: Sendable {
    public let rota: [Int]
    public let custo: Int?
    public let melhorou: Bool
}

public struct EstimativaForcaBruta: Sendable {
    public let rotasAvaliadas: Int
    public let segundosMedidos: Double
    public let rotasTotais: Double
    public var rotasPorSegundo: Double { Double(rotasAvaliadas) / max(segundosMedidos, 1e-9) }
    public var segundosEstimados: Double { rotasTotais / rotasPorSegundo }
    public var fracaoConcluida: Double { Double(rotasAvaliadas) / rotasTotais }
    public let melhorParcial: [Int]
    public let custoMelhorParcial: Int?
    public let amostras: [AmostraRota]
}

/// Roda a força bruta de verdade por `segundos` e extrapola o tempo total.
public func estimarForcaBruta(_ g: Grafo, origem: Int = 0, segundos: Double = 2.0) -> EstimativaForcaBruta {
    var resto = (0..<g.n).filter { $0 != origem }
    let m = g.adjacencia
    var avaliadas = 0
    var melhor = INF
    var melhorRota: [Int] = []
    let relogio = ContinuousClock()
    let inicio = relogio.now
    let limite = Duration.milliseconds(Int(segundos * 1000))
    var continuar = true
    var amostras: [AmostraRota] = []
    func registrar(_ total: Int, melhorou: Bool) {
        guard amostras.count < 3000 else { return }
        amostras.append(AmostraRota(rota: [origem] + resto, custo: total < INF ? total : nil, melhorou: melhorou))
    }
    while continuar {
        for lote in 0..<100_000 {
            var total = m[origem][resto[0]]
            var k = 0
            while k < resto.count - 1 && total < INF {
                total += m[resto[k]][resto[k + 1]]
                k += 1
            }
            if total < melhor {
                melhor = total
                melhorRota = [origem] + resto
                registrar(total, melhorou: true)
            } else if avaliadas < 12 || lote == 0 {
                registrar(total, melhorou: false)
            }
            avaliadas += 1
            if !proximaPermutacao(&resto) { continuar = false; break }
        }
        if relogio.now - inicio > limite { continuar = false }
    }
    let gasto = milissegundos(relogio.now - inicio) / 1000
    return EstimativaForcaBruta(rotasAvaliadas: avaliadas, segundosMedidos: gasto,
                                rotasTotais: fatorial(g.n - 1),
                                melhorParcial: melhorRota,
                                custoMelhorParcial: melhor < INF ? melhor : nil,
                                amostras: amostras)
}

// MARK: - Held-Karp (1962) — programação dinâmica, versão caminho aberto

public struct CamadaHeldKarp: Sendable {
    public let tamanho: Int
    public let estados: Int
    public let melhorParcial: [Int]
    public let custoParcial: Int
    public let exemplos: [AmostraRota]
}

public struct ResultadoHeldKarp: Sendable {
    /// Sequência ótima (começa na origem, sem voltar). Vazia se não existir sequência válida.
    public let rota: [Int]
    public let custo: Int
    public let estadosCalculados: Int
    public let camadas: [CamadaHeldKarp]
    public let tempoMs: Double
}

/// C(S, j) = menor custo de uma sequência que sai da origem, usa exatamente as peças de S e termina em j.
/// Ligações incompatíveis (INF) são simplesmente ignoradas: nenhuma peça é repetida.
public func heldKarp(custo d: [[Int]], origem: Int = 0) -> ResultadoHeldKarp {
    let n = d.count
    precondition(n >= 2 && n <= 24, "Held-Karp: use entre 2 e 24 vértices")
    let outros = (0..<n).filter { $0 != origem }
    let m = n - 1
    let total = 1 << m
    let infinito = Int32.max
    var dp = [Int32](repeating: infinito, count: total * m)
    var pai = [Int8](repeating: -1, count: total * m)
    var c = [Int32](repeating: -1, count: n * n)   // −1 = incompatível
    let todos = [origem] + outros
    for i in 0..<n {
        for j in 0..<n {
            let w = d[todos[i]][todos[j]]
            c[i * n + j] = w >= INF ? -1 : Int32(w)
        }
    }

    var melhorCusto = INF
    var ultimo = -1
    let t = ContinuousClock().measure {
        dp.withUnsafeMutableBufferPointer { dp in
            pai.withUnsafeMutableBufferPointer { pai in
                for k in 0..<m where c[k + 1] >= 0 { dp[(1 << k) * m + k] = c[k + 1] }
                for s in 1..<total {
                    for k in 0..<m where (s >> k) & 1 == 1 {
                        let atual = dp[s * m + k]
                        if atual == infinito { continue }
                        let base = (k + 1) * n
                        for j in 0..<m where (s >> j) & 1 == 0 {
                            let w = c[base + j + 1]
                            if w < 0 { continue }
                            let novo = atual &+ w
                            let idx = (s | (1 << j)) * m + j
                            if novo < dp[idx] {
                                dp[idx] = novo
                                pai[idx] = Int8(k)
                            }
                        }
                    }
                }
                let cheio = total - 1
                for k in 0..<m {
                    let v = dp[cheio * m + k]
                    if v == infinito { continue }
                    if Int(v) < melhorCusto { melhorCusto = Int(v); ultimo = k }
                }
            }
        }
    }

    func reconstruir(_ conjunto: Int, _ fim: Int) -> [Int] {
        var r: [Int] = []
        var s = conjunto
        var k = fim
        while k != -1 {
            r.append(outros[k])
            let p = Int(pai[s * m + k])
            s ^= (1 << k)
            k = p
        }
        return [origem] + r.reversed()
    }

    var melhorPorTamanho = Array(repeating: (custo: Int32.max, s: 0, k: -1), count: m + 1)
    for s in 1..<total {
        let tam = s.nonzeroBitCount
        for k in 0..<m where (s >> k) & 1 == 1 {
            let v = dp[s * m + k]
            if v < melhorPorTamanho[tam].custo { melhorPorTamanho[tam] = (v, s, k) }
        }
    }
    var camadas: [CamadaHeldKarp] = []
    var rng = SystemRandomNumberGenerator()
    for tam in 1...m {
        let e = melhorPorTamanho[tam]
        let estados = Int(binomial(m, tam)) * tam
        var exemplos: [AmostraRota] = []
        var tentativas = 0
        while exemplos.count < min(2, estados) && tentativas < 40 {
            tentativas += 1
            var bits = Array(0..<m)
            bits.shuffle(using: &rng)
            let escolhidos = bits.prefix(tam)
            let conj = escolhidos.reduce(0) { $0 | (1 << $1) }
            guard let fim = escolhidos.randomElement(using: &rng) else { continue }
            let v = dp[conj * m + fim]
            if v == infinito { continue }
            exemplos.append(AmostraRota(rota: reconstruir(conj, fim), custo: Int(v), melhorou: false))
        }
        camadas.append(CamadaHeldKarp(tamanho: tam, estados: estados,
                                      melhorParcial: e.k >= 0 ? reconstruir(e.s, e.k) : [],
                                      custoParcial: e.k >= 0 ? Int(e.custo) : 0,
                                      exemplos: exemplos))
    }

    return ResultadoHeldKarp(rota: ultimo >= 0 ? reconstruir(total - 1, ultimo) : [],
                             custo: melhorCusto,
                             estadosCalculados: m * (1 << (m - 1)),
                             camadas: camadas, tempoMs: milissegundos(t))
}

public func binomial(_ n: Int, _ k: Int) -> Double {
    if k < 0 || k > n { return 0 }
    var r = 1.0
    for i in 0..<min(k, n - k) { r = r * Double(n - i) / Double(i + 1) }
    return r.rounded()
}
