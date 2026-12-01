import Foundation

/// Custo "infinito": par de alvos sem giro direto permitido.
public let INF = Int.max / 4

/// Um alvo celeste (vértice do grafo).
public struct Vertice: Identifiable, Hashable, Sendable {
    /// Índice interno, começa em 0.
    public let id: Int
    /// Número exibido na imagem original (começa em 1).
    public var rotulo: Int { id + 1 }
    /// Posição em pixels na imagem original (usada no grafo 2D e projetada na esfera celeste 3D).
    public let x: Double
    public let y: Double
    /// Nome do alvo, só para a narrativa da apresentação.
    public let nome: String
}

/// Aresta não-direcionada, normalizada (a < b) para servir de chave.
public struct Aresta: Hashable, Sendable {
    public let a: Int
    public let b: Int
    public init(_ u: Int, _ v: Int) {
        a = min(u, v)
        b = max(u, v)
    }
}

/// Aresta com peso (tempo de reposicionamento do telescópio).
public struct ArestaPeso: Hashable, Sendable {
    public let aresta: Aresta
    public let peso: Int
}

public struct Grafo: Sendable {
    public let nome: String
    public let vertices: [Vertice]
    public let arestas: [ArestaPeso]
    /// Matriz de adjacência do grafo ORIGINAL (INF onde o giro direto é proibido).
    public let adjacencia: [[Int]]

    public var n: Int { vertices.count }

    /// - Parameter arestas: tuplas (u, v, peso) com vértices numerados a partir de 1, como na imagem.
    public init(nome: String, vertices: [Vertice], arestas lista: [(Int, Int, Int)]) {
        self.nome = nome
        self.vertices = vertices
        let n = vertices.count
        var m = Array(repeating: Array(repeating: INF, count: n), count: n)
        for i in 0..<n { m[i][i] = 0 }
        var arestas: [ArestaPeso] = []
        for (u, v, w) in lista {
            precondition(u >= 1 && u <= n && v >= 1 && v <= n && u != v, "Aresta inválida \(u)-\(v)")
            m[u - 1][v - 1] = w
            m[v - 1][u - 1] = w
            arestas.append(ArestaPeso(aresta: Aresta(u - 1, v - 1), peso: w))
        }
        self.adjacencia = m
        self.arestas = arestas
    }

    public func peso(_ u: Int, _ v: Int) -> Int? {
        let w = adjacencia[u][v]
        return w >= INF ? nil : w
    }

    public func existeAresta(_ u: Int, _ v: Int) -> Bool { peso(u, v) != nil }

    public func vizinhos(de u: Int) -> [Int] {
        (0..<n).filter { $0 != u && adjacencia[u][$0] < INF }
    }

    /// Pares de alvos sem giro direto (as "zonas de exclusão").
    public var paresProibidos: [Aresta] {
        var r: [Aresta] = []
        for i in 0..<n {
            for j in (i + 1)..<n where adjacencia[i][j] >= INF {
                r.append(Aresta(i, j))
            }
        }
        return r
    }

    /// Custo de uma sequência no grafo (nil se usar algum giro proibido).
    public func custoNoGrafo(_ rota: [Int]) -> Int? {
        guard rota.count > 1 else { return 0 }
        var total = 0
        for i in 0..<(rota.count - 1) {
            guard let w = peso(rota[i], rota[i + 1]) else { return nil }
            total += w
        }
        return total
    }
}
