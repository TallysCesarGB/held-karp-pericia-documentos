import SwiftUI
import Observation
import MontagemCore

@MainActor
@Observable
final class ModeloSimulacao {

    enum Tamanho: String, CaseIterable, Identifiable {
        case pequeno, grande
        var id: String { rawValue }
        var titulo: String { self == .pequeno ? "5 \(Tema.vocabulario.pecas)" : "18 \(Tema.vocabulario.pecas)" }
        var grafo: Grafo { self == .pequeno ? Dados.pequeno : Dados.grande }
    }

    // MARK: Estado

    var tamanho: Tamanho = .pequeno {
        didSet { if tamanho != oldValue { Task { await recarregar() } } }
    }
    var capitulo: Capitulo = .forcaBruta {
        didSet { if capitulo != oldValue { montarQuadros() } }
    }
    /// Tela do laboratório (algoritmos executados separadamente).
    var noLaboratorio = false {
        didSet {
            if noLaboratorio != oldValue {
                pausar()
                if !noLaboratorio { pararAnalise() }
                versao += 1
            }
        }
    }
    var mostrarPaineis = true
    /// Visibilidade da barra lateral (o card de narração some junto com ela).
    var visibilidadeColunas: NavigationSplitViewVisibility = .all
    var barraLateralVisivel: Bool { visibilidadeColunas != .detailOnly }

    // MARK: Laboratório
    private(set) var execucoes: [Tamanho: [AlgoritmoID: Execucao]] = [:]
    private(set) var executando: Set<AlgoritmoID> = []
    private(set) var selecionadoLab: AlgoritmoID? = nil
    /// Animação "piscando" das rotas analisadas pelo algoritmo selecionado.
    private(set) var quadrosLab: [Quadro] = []
    private(set) var indiceLab = 0
    private(set) var analisando = false
    @ObservationIgnored private var tarefaAnalise: Task<Void, Never>?
    /// "Executar todos" em andamento (cards compactos, ranking escondido).
    private(set) var rodandoTodos = false
    /// Card de ranking detalhado.
    var rankingVisivel = false
    /// Execução que falhou (força bruta no problema grande): o aviso aparece por 1,25 s.
    private(set) var falha: Execucao? = nil
    /// Limite da força bruta no grafo grande (segundos).
    var limiteForcaBruta: Double = 5
    private(set) var roteiros: [Tamanho: Roteiro] = [:]
    /// Material da reconstrução (fragmentos de DNA / tiras da página), gerado a partir da ordem correta.
    private(set) var dados: [Tamanho: DadosMontagem] = [:]
    var dadosAtuais: DadosMontagem? { dados[tamanho] }
    private(set) var carregando = false
    private(set) var quadros: [Quadro] = []
    private(set) var indice = 0
    /// Muda a cada troca de quadro; a cena 3D usa para saber quando reaplicar.
    private(set) var versao = 0
    private(set) var tocando = false
    var velocidade: Double = 1.0
    var mostrarMatriz = false

    // Câmera (arrastar para olhar ao redor)
    var guinada: Float = 0
    var arfagem: Float = 0
    /// 1 = enquadramento padrão; maior = mais perto.
    private(set) var zoom: Float = 1
    static let zoomMinimo: Float = 0.6
    static let zoomMaximo: Float = 4

    @ObservationIgnored private var tarefaReproducao: Task<Void, Never>?
    /// Cena 3D criada uma única vez (fora da observação).
    @ObservationIgnored let cena = CenaMontagem()

    var grafo: Grafo { tamanho.grafo }
    var roteiro: Roteiro? { roteiros[tamanho] }
    var quadro: Quadro? {
        if noLaboratorio { return quadroLaboratorio }
        return quadros.indices.contains(indice) ? quadros[indice] : nil
    }

    var execucoesAtuais: [AlgoritmoID: Execucao] { execucoes[tamanho] ?? [:] }
    var rankingAtual: [Execucao] { ranking(Array(execucoesAtuais.values)) }
    /// Melhor custo de referência: o de um método exato completo, se houver; senão o menor encontrado.
    var custoReferencia: Int? {
        let v = execucoesAtuais.values
        return v.filter { $0.exato && $0.completa }.compactMap(\.custo).min() ?? v.compactMap(\.custo).min()
    }

    private var quadroLaboratorio: Quadro {
        if quadrosLab.indices.contains(indiceLab) { return quadrosLab[indiceLab] }
        if let s = selecionadoLab, let e = execucoesAtuais[s] { return e.quadro() }
        var q = Quadro(titulo: "Laboratório", narracao: "Escolha um algoritmo e clique em Executar, ou rode todos para montar o ranking.")
        q.apontarPara = 0
        return q
    }

    // MARK: Carregamento

    func iniciar() async { await recarregar() }

    func recarregar() async {
        pausar()
        pararAnalise()
        quadrosLab = []
        let chave = tamanho
        if roteiros[chave] == nil {
            carregando = true
            let g = chave.grafo
            let r = await Task.detached(priority: .userInitiated) {
                Roteiro.calcular(g, vocabulario: Tema.vocabulario, segundosForcaBruta: 2.0)
            }.value
            roteiros[chave] = r
            dados[chave] = Tema.gerarDados(grafo: g, ordem: r.ordemCorreta)
            carregando = false
        }
        if chave == tamanho {
            selecionadoLab = execucoes[chave]?.keys.contains(selecionadoLab ?? .forcaBruta) == true ? selecionadoLab : nil
            montarQuadros()
        }
    }

    private func montarQuadros() {
        pausar()
        quadros = roteiro?.quadros(capitulo) ?? []
        indice = 0
        versao += 1
    }

    // MARK: Navegação

    func irPara(_ i: Int) {
        guard quadros.indices.contains(i) else { return }
        indice = i
        versao += 1
    }

    func avancar() {
        guard !noLaboratorio else { return }
        if indice < quadros.count - 1 { irPara(indice + 1) } else { pausar() }
    }

    func voltar() { pausar(); irPara(indice - 1) }

    func reiniciar() { pausar(); irPara(0) }

    func proximoCapitulo() {
        guard !noLaboratorio else { return }
        if let c = Capitulo(rawValue: capitulo.rawValue + 1) { capitulo = c }
    }

    func capituloAnterior() {
        guard !noLaboratorio else { return }
        if let c = Capitulo(rawValue: capitulo.rawValue - 1) { capitulo = c }
    }

    // MARK: Laboratório

    /// Seleciona um resultado e reproduz a análise (as rotas piscando) desde o início.
    func selecionar(_ a: AlgoritmoID) {
        guard execucoesAtuais[a] != nil else { return }
        Task { await apresentar(a) }
    }

    /// Pisca as rotas analisadas e termina na rota encontrada. Retorna quando a animação acaba.
    func reproduzirAnalise(_ a: AlgoritmoID) async {
        guard let e = execucoesAtuais[a] else { return }
        tarefaAnalise?.cancel()
        selecionadoLab = a
        quadrosLab = e.quadros()
        indiceLab = 0
        analisando = true
        versao += 1
        let tarefa = Task { [weak self] in
            guard let self else { return }
            var i = 0
            while i < self.quadrosLab.count {
                if Task.isCancelled { return }
                self.indiceLab = i
                self.analisando = i < self.quadrosLab.count - 1
                self.versao += 1
                try? await Task.sleep(for: .seconds(Self.duracaoEfetiva(self.quadrosLab[i], velocidade: self.velocidade)))
                i += 1
            }
            self.analisando = false
        }
        tarefaAnalise = tarefa
        await tarefa.value
    }

    /// Vai direto para a rota final do algoritmo selecionado.
    func pularAnalise() {
        tarefaAnalise?.cancel()
        guard !quadrosLab.isEmpty else { return }
        indiceLab = quadrosLab.count - 1
        analisando = false
        versao += 1
    }

    private func pararAnalise() {
        tarefaAnalise?.cancel()
        tarefaAnalise = nil
        analisando = false
    }

    func executarNoLaboratorio(_ a: AlgoritmoID, mostrarRanking: Bool = true) async {
        guard !executando.contains(a) else { return }
        let chave = tamanho
        let g = chave.grafo
        let limite = limiteForcaBruta
        executando.insert(a)
        let e = await Task.detached(priority: .userInitiated) {
            executar(a, em: g, vocabulario: Tema.vocabulario, limiteSegundos: limite)
        }.value
        executando.remove(a)
        execucoes[chave, default: [:]][a] = e
        if mostrarRanking && chave == tamanho {
            Task {
                await self.apresentar(a)
                self.rankingVisivel = true
            }
        }
    }

    /// Mostra o resultado de uma execução: o aviso de falha (1,25 s) ou a análise piscando + o percurso.
    func apresentar(_ a: AlgoritmoID) async {
        guard let e = execucoesAtuais[a] else { return }
        if !e.valida && !e.completa {
            falha = e
            try? await Task.sleep(for: .seconds(1.25))
            falha = nil
        } else {
            await reproduzirAnalise(a)
        }
    }

    /// Roda um de cada vez (para um não atrapalhar a medição de tempo do outro) e, depois de cada
    /// um, mostra a análise e o percurso (ou o aviso de falha) antes de seguir para o próximo.
    func executarTodos() async {
        guard !rodandoTodos else { return }
        rodandoTodos = true
        rankingVisivel = false
        let chave = tamanho
        var ultimoApresentado: AlgoritmoID? = nil
        for a in AlgoritmoID.allCases {
            guard chave == tamanho, noLaboratorio else { break }
            await executarNoLaboratorio(a, mostrarRanking: false)
            guard chave == tamanho, noLaboratorio else { break }
            await apresentar(a)
            if execucoesAtuais[a]?.valida == true { ultimoApresentado = a }
        }
        rodandoTodos = false
        guard chave == tamanho, noLaboratorio, !execucoesAtuais.isEmpty else { return }
        if let vencedor = rankingAtual.first?.algoritmo, vencedor != ultimoApresentado,
           let q = execucoesAtuais[vencedor]?.quadro() {
            // Mostra de novo o percurso (e a remontagem) do vencedor antes do ranking
            selecionadoLab = vencedor
            quadrosLab = []
            versao += 1
            try? await Task.sleep(for: .seconds(Self.duracaoEfetiva(q, velocidade: velocidade)))
        }
        rankingVisivel = true
    }

    func limparLaboratorio() {
        pararAnalise()
        execucoes[tamanho] = [:]
        selecionadoLab = nil
        quadrosLab = []
        rankingVisivel = false
        versao += 1
    }

    func recentralizar() {
        guinada = 0
        arfagem = 0
        zoom = 1
    }

    func definirZoom(_ z: Float) { zoom = min(max(z, Self.zoomMinimo), Self.zoomMaximo) }
    func aproximar() { definirZoom(zoom * 1.2) }
    func afastar() { definirZoom(zoom / 1.2) }

    // MARK: Reprodução

    func alternarReproducao() { tocando ? pausar() : tocar() }

    func tocar() {
        guard !quadros.isEmpty, !noLaboratorio else { return }
        if indice >= quadros.count - 1 { irPara(0) }
        tocando = true
        tarefaReproducao?.cancel()
        tarefaReproducao = Task { [weak self] in
            while true {
                guard let self, self.tocando, !Task.isCancelled else { return }
                let espera = Self.duracaoEfetiva(self.quadro, velocidade: self.velocidade)
                try? await Task.sleep(for: .seconds(espera))
                guard !Task.isCancelled, self.tocando else { return }
                if self.indice < self.quadros.count - 1 {
                    self.irPara(self.indice + 1)
                } else {
                    self.tocando = false
                    return
                }
            }
        }
    }

    func pausar() {
        tocando = false
        tarefaReproducao?.cancel()
        tarefaReproducao = nil
    }

    // MARK: Tempo de animação (compartilhado com a cena 3D)

    /// Tempo de cada passo do leitor quando ele percorre uma sequência.
    static func tempoPorGiro(_ q: Quadro, velocidade: Double) -> Double {
        let giros = max(q.rotaPrincipal.count - 1, 1)
        let base = min(max(q.duracao * 0.8 / Double(giros), 0.12), 0.55)
        return base / velocidade
    }

    static func duracaoEfetiva(_ q: Quadro?, velocidade: Double) -> Double {
        guard let q else { return 1 }
        var d = q.duracao / velocidade
        if q.percorrerRota && q.rotaPrincipal.count > 1 {
            let percurso = Double(q.rotaPrincipal.count - 1) * tempoPorGiro(q, velocidade: velocidade)
            d = max(d, percurso + 0.8 / velocidade)
            if q.montarAoFinal {
                // 0,3 s antes do percurso + 0,4 s de pausa + 1,2 s de remontagem + tempo para ver o resultado
                d = max(d, 0.3 + percurso + 0.4 + 1.2 + 2.2)
            }
        }
        return d
    }
}
