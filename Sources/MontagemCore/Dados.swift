import Foundation

/// Os dois grafos da imagem da apresentação — mesmos vértices, mesmas arestas, mesmos pesos.
/// Os nomes de cada vértice vêm do tema do app (fragmento de DNA ou tira de papel).
/// Posições (x, y) = centro de cada vértice em pixels na imagem original.
public enum Dados {

    // MARK: - Grafo pequeno (5 alvos) — lado esquerdo da imagem

    public static let pequeno: Grafo = {
        let v: [(Double, Double, String)] = [
            (78, 593, ""),
            (425, 342, ""),
            (740, 590, ""),
            (232, 903, ""),
            (563, 905, "")
        ]
        let vertices = v.enumerated().map { Vertice(id: $0.offset, x: $0.element.0, y: $0.element.1, nome: $0.element.2) }
        return Grafo(nome: "5 peças", vertices: vertices, arestas: [
            (1, 2, 2), (1, 4, 3), (1, 5, 6),
            (2, 3, 4), (2, 4, 3),
            (3, 4, 7), (3, 5, 3),
            (4, 5, 3)
        ])
    }()

    // MARK: - Grafo grande (18 alvos) — lado direito da imagem

    /// ATENÇÃO: na imagem, o rótulo "56" fica entre as arestas 4–14 e 9–14 e uma das duas
    /// ficou sem peso legível. Assumimos 4–14 = 56 e 9–14 = 56.
    /// Validação: para QUALQUER peso de 9–14 ≥ 15 a sequência ótima e o custo (369) não mudam.
    public static let pesoAresta9_14 = 56

    public static let grande: Grafo = {
        let v: [(Double, Double, String)] = [
            (1131, 614, ""),
            (1197, 407, ""),
            (1461, 348, ""),
            (1755, 315, ""),
            (2097, 483, ""),
            (2107, 313, ""),
            (2253, 225, ""),
            (1402, 654, ""),
            (1655, 555, ""),
            (1910, 615, ""),
            (2213, 607, ""),
            (1255, 858, ""),
            (1570, 862, ""),
            (1812, 880, ""),
            (1998, 772, ""),
            (1675, 1020, ""),
            (1968, 992, ""),
            (2145, 963, "")
        ]
        let vertices = v.enumerated().map { Vertice(id: $0.offset, x: $0.element.0, y: $0.element.1, nome: $0.element.2) }
        return Grafo(nome: "18 peças", vertices: vertices, arestas: [
            (1, 2, 20), (1, 8, 29), (1, 12, 29), (1, 13, 37),
            (2, 3, 25), (2, 8, 28), (2, 12, 39),
            (3, 4, 25), (3, 8, 30), (3, 13, 54),
            (4, 5, 39), (4, 6, 32), (4, 7, 42), (4, 9, 23), (4, 10, 33), (4, 14, 56),
            (5, 6, 12), (5, 7, 26), (5, 10, 19),
            (6, 7, 17), (6, 10, 35), (6, 11, 30),
            (7, 11, 38),
            (8, 12, 25), (8, 13, 22),
            (9, 10, 26), (9, 13, 34), (9, 14, pesoAresta9_14), (9, 16, 43),
            (10, 11, 24), (10, 14, 30), (10, 15, 19),
            (11, 15, 26), (11, 18, 36),
            (12, 13, 27), (12, 16, 43),
            (13, 14, 24), (13, 16, 19),
            (14, 15, 20), (14, 16, 19), (14, 17, 17),
            (15, 17, 18), (15, 18, 21),
            (16, 17, 26),
            (17, 18, 15)
        ])
    }()
}
