import Foundation

// MARK: - Quadro (um "frame" da simulação)

public struct Metrica: Hashable, Sendable {
    public let rotulo: String
    public let valor: String
    public let destaque: Bool
    public init(_ rotulo: String, _ valor: String, destaque: Bool = false) {
        self.rotulo = rotulo
        self.valor = valor
        self.destaque = destaque
    }
}

public struct Quadro: Sendable {
    public var titulo: String
    public var narracao: String
    /// Sequência de alvos da rota principal. Pares consecutivos sem aresta são desenhados como giro proibido.
    public var rotaPrincipal: [Int] = []
    /// Rota secundária (melhor até agora / heurística, nos resultados).
    public var rotaComparacao: [Int] = []
    public var arestasCandidatas: Set<Aresta> = []
    public var arestasArvore: Set<Aresta> = []
    public var nosCandidatos: Set<Int> = []
    public var nosVisitados: Set<Int> = []
    public var noAtual: Int? = nil
    public var noTravado: Int? = nil
    public var rotulosNos: [Int: String] = [:]
    /// Alvo para onde o telescópio aponta.
    public var apontarPara: Int? = 0
    /// Se verdadeiro, o telescópio percorre a rota principal inteira.
    public var percorrerRota: Bool = false
    public var mostrarProibidos: Bool = false
    /// Ao terminar o percurso, remonta as peças na cena (página / contig).
    public var montarAoFinal: Bool = false
    public var metricas: [Metrica] = []
    /// Segundos sugeridos na reprodução automática.
    public var duracao: Double = 1.6

    public init(titulo: String, narracao: String) {
        self.titulo = titulo
        self.narracao = narracao
    }
}

// MARK: - Formatação pt-BR

public enum Fmt {
    static let locale = Locale(identifier: "pt_BR")
    public static func int(_ v: Int) -> String { v.formatted(.number.locale(locale)) }
    public static func num(_ v: Double, casas: Int = 0) -> String {
        v.formatted(.number.precision(.fractionLength(casas)).locale(locale))
    }
    public static func ms(_ v: Double) -> String {
        v < 1 ? "\(num(v * 1000, casas: 0)) µs" : "\(num(v, casas: v < 10 ? 2 : 0)) ms"
    }
    /// Números grandes por extenso: "412 milhões", "3,6 bilhões"… (notação científica só acima de quatrilhões).
    public static func grande(_ v: Double) -> String {
        if v < 1e6 { return num(v) }
        let escalas: [(Double, String, String)] = [(1e6, "milhão", "milhões"), (1e9, "bilhão", "bilhões"),
                                                    (1e12, "trilhão", "trilhões"), (1e15, "quatrilhão", "quatrilhões")]
        for (base, um, varios) in escalas.reversed() where v >= base && v < base * 1000 {
            let x = v / base
            return "\(num(x, casas: x < 10 ? 1 : 0)) \(x < 2 ? um : varios)"
        }
        let exp = Int(floor(log10(v)))
        let mant = v / pow(10, Double(exp))
        return "\(num(mant, casas: 2)) × 10^\(exp)"
    }
    /// Duração legível: segundos, minutos, horas, dias ou anos.
    public static func duracao(_ s: Double) -> String {
        switch s {
        case ..<60: return "\(num(s, casas: 1)) s"
        case ..<3600: return "\(num(s / 60, casas: 1)) min"
        case ..<86_400: return "\(num(s / 3600, casas: 1)) h"
        case ..<(365.25 * 86_400): return "\(num(s / 86_400, casas: 0)) dias"
        default:
            let anos = s / (365.25 * 86_400)
            return anos < 1e6 ? "\(num(anos, casas: anos < 10 ? 1 : 0)) anos" : "\(grande(anos)) anos"
        }
    }
    public static func rota(_ r: [Int]) -> String { r.map { String($0 + 1) }.joined(separator: " → ") }
}

