import SwiftUI
import RealityKit
import AppKit
import simd
import MontagemCore

// MARK: - View

struct CenaView: View {
    @Environment(ModeloSimulacao.self) private var modelo
    @State private var inicioArrasto: (guinada: Float, arfagem: Float)? = nil
    @State private var zoomInicialPinca: Float? = nil
    @State private var mouseSobreCena = false
    @State private var monitorRoda: Any? = nil

    var body: some View {
        let cena = modelo.cena
        RealityView { content in
            content.camera = .virtual
            content.add(cena.raiz)
            cena.sincronizar(com: modelo)
        } update: { _ in
            cena.sincronizar(com: modelo)
        }
        .gesture(
            DragGesture(minimumDistance: 2)
                .onChanged { v in
                    let base = inicioArrasto ?? (guinada: modelo.guinada, arfagem: modelo.arfagem)
                    if inicioArrasto == nil { inicioArrasto = base }
                    modelo.guinada = min(max(base.guinada + Float(v.translation.width) * 0.003, -0.9), 0.9)
                    modelo.arfagem = min(max(base.arfagem + Float(v.translation.height) * 0.003, -0.6), 0.6)
                }
                .onEnded { _ in inicioArrasto = nil }
        )
        .simultaneousGesture(
            MagnifyGesture()
                .onChanged { v in
                    let base = zoomInicialPinca ?? modelo.zoom
                    if zoomInicialPinca == nil { zoomInicialPinca = base }
                    modelo.definirZoom(base * Float(v.magnification))
                }
                .onEnded { _ in zoomInicialPinca = nil }
        )
        .onTapGesture(count: 2) { withAnimation { modelo.recentralizar() } }
        .onContinuousHover { fase in
            if case .active = fase { mouseSobreCena = true } else { mouseSobreCena = false }
        }
        .onAppear {
            guard monitorRoda == nil else { return }
            monitorRoda = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { evento in
                let dy = Float(evento.scrollingDeltaY)
                let preciso = evento.hasPreciseScrollingDeltas
                let consumir = MainActor.assumeIsolated { () -> Bool in
                    guard mouseSobreCena else { return false }
                    modelo.definirZoom(modelo.zoom * (1 + dy * (preciso ? 0.01 : 0.1)))
                    return true
                }
                return consumir ? nil : evento
            }
        }
        .onDisappear {
            if let m = monitorRoda { NSEvent.removeMonitor(m) }
            monitorRoda = nil
        }
    }
}

// MARK: - Cena 3D: as peças dispostas como no grafo da imagem, num painel à frente da câmera

@MainActor
final class CenaMontagem {

    enum PapelArco { case oculto, normal, proibido, arvore, candidata, comparacao, pendente, principal, proibidoUsado }
    enum PapelNo { case normal, inicio, visitado, candidato, atual, travado }

    private struct Arco {
        let fino: ModelEntity
        let grosso: ModelEntity
        let real: Bool
    }

    let raiz = Entity()
    private let camera = PerspectiveCamera()
    private let campoDeVisao: Float = 60
    /// Centro do painel; gira com o arrasto.
    private let pivo = Entity()
    private var conteudo = Entity()
    private let leitor = Entity()
    private var posicoes: [SIMD3<Float>] = []
    private var halos: [ModelEntity] = []
    private var arcos: [Aresta: Arco] = [:]
    /// Arestas e pesos (somem quando as peças são remontadas).
    private var camadaGrafo = Entity()
    /// Halos e números das peças.
    private var camadaMarcas = Entity()
    private var pecas: [Entity] = []
    private var transformOriginal: [Transform] = []
    private var tamanhos: [SIMD2<Float>] = []
    private var montado = false
    /// Rótulo de peso de cada ligação (no modo "barbante", só aparece quando a ligação é feita).
    private var rotulosPeso: [Aresta: Entity] = [:]
    /// Barbantes amarrados durante o percurso (modo barbante).
    private var camadaFios = Entity()
    private var grafoAtual: Grafo?
    private var chaveConstruida = ""
    private var versaoAplicada = -1
    private var tarefaPercurso: Task<Void, Never>?

    private let distancia: Float = 10

    init() {
        GiroComponent.registerComponent()
        GiroSystem.registerSystem()
        montarFixos()
    }

    // MARK: Sincronização

    func sincronizar(com modelo: ModeloSimulacao) {
        let g = modelo.grafo
        let dados = modelo.dadosAtuais
        let chave = g.nome + (dados == nil ? "" : "+dados")
        if chave != chaveConstruida {
            construir(g, dados: dados)
            chaveConstruida = chave
            versaoAplicada = -1
        }
        camera.camera.fieldOfViewInDegrees = campoDeVisao / modelo.zoom
        let rotX = simd_quatf(angle: modelo.arfagem + Tema.inclinacaoCena, axis: [1, 0, 0])
        let rotY = simd_quatf(angle: modelo.guinada, axis: [0, 1, 0])
        pivo.orientation = rotX * rotY
        if modelo.versao != versaoAplicada, let q = modelo.quadro {
            versaoAplicada = modelo.versao
            aplicar(q, grafo: g, velocidade: modelo.velocidade)
        }
    }

    // MARK: Elementos fixos

    private func montarFixos() {
        camera.camera.fieldOfViewInDegrees = campoDeVisao
        camera.look(at: Tema.cameraAlvo, from: Tema.cameraPosicao, relativeTo: nil)
        raiz.addChild(camera)

        let luz = DirectionalLight()
        luz.light.intensity = Tema.intensidadeLuzGeral
        luz.look(at: [0, 0, -distancia], from: [2, 4, 2], relativeTo: nil)
        raiz.addChild(luz)

        pivo.position = [0, 0.35, -distancia]
        raiz.addChild(pivo)
        pivo.addChild(conteudo)

        // Ambiente do tema (fundo, mesa, partículas…) e o leitor que percorre a sequência
        Tema.montarAmbiente(raiz: raiz, pivo: pivo, distancia: distancia)
        leitor.addChild(Tema.criarLeitor())
        pivo.addChild(leitor)
    }

    // MARK: Construção

    /// Mapeia a posição (x, y) da imagem para o painel: mesma disposição do grafo original.
    private func projetar(_ g: Grafo) -> [SIMD3<Float>] {
        let xs = g.vertices.map(\.x), ys = g.vertices.map(\.y)
        let minX = xs.min()!, maxX = xs.max()!, minY = ys.min()!, maxY = ys.max()!
        let cx = (minX + maxX) / 2, cy = (minY + maxY) / 2
        let escala = Float(min(Double(Tema.larguraGrafo) / (maxX - minX), Double(Tema.alturaGrafo) / (maxY - minY)))
        return g.vertices.map { v in
            SIMD3<Float>(Float(v.x - cx) * escala, -Float(v.y - cy) * escala, 0)
        }
    }

    private func construir(_ g: Grafo, dados: DadosMontagem?) {
        tarefaPercurso?.cancel()
        conteudo.removeFromParent()
        conteudo = Entity()
        pivo.addChild(conteudo)
        posicoes = projetar(g)
        halos = []
        arcos = [:]
        rotulosPeso = [:]
        pecas = []
        transformOriginal = []
        tamanhos = []
        montado = false
        camadaGrafo = Entity()
        camadaMarcas = Entity()
        camadaFios = Entity()
        conteudo.addChild(camadaGrafo)
        conteudo.addChild(camadaMarcas)
        camadaGrafo.addChild(camadaFios)
        grafoAtual = g

        // Ligações para TODOS os pares (as incompatíveis ficam ocultas até serem necessárias)
        for i in 0..<g.n {
            for j in (i + 1)..<g.n {
                let a = posicoes[i] + [0, 0, -0.08], b = posicoes[j] + [0, 0, -0.08]
                guard let fino = malhaTubo(a, b, raio: 0.022), let grosso = malhaTubo(a, b, raio: 0.06) else { continue }
                let ef = ModelEntity(mesh: fino, materials: [materialArco(.normal)])
                let eg = ModelEntity(mesh: grosso, materials: [materialArco(.principal)])
                eg.isEnabled = false
                camadaGrafo.addChild(ef)
                camadaGrafo.addChild(eg)
                arcos[Aresta(i, j)] = Arco(fino: ef, grosso: eg, real: g.existeAresta(i, j))
            }
        }

        // Pesos
        for ap in g.arestas {
            let meio = (posicoes[ap.aresta.a] + posicoes[ap.aresta.b]) / 2 + [0, 0, 0.02]
            let rotulo = rotulo3D("\(ap.peso)", tamanho: 0.24, cor: Paleta.texto)
            rotulo.position = meio
            camadaGrafo.addChild(rotulo)
            rotulosPeso[ap.aresta] = rotulo
        }

        // Peças
        for (i, p) in posicoes.enumerated() {
            let peca = Tema.objeto3D(i, dados: dados)
            peca.entidade.position = p
            conteudo.addChild(peca.entidade)
            pecas.append(peca.entidade)
            transformOriginal.append(peca.entidade.transform)
            tamanhos.append(peca.tamanho)

            let t = peca.tamanho
            let halo = ModelEntity(mesh: .generateBox(size: [t.x * 1.35 + 0.12, t.y * 1.12 + 0.12, 0.01], cornerRadius: 0.05),
                                   materials: [materialHalo(Paleta.principal, 0.3)])
            halo.position = p + [0, 0, -0.12]
            halo.isEnabled = false
            camadaMarcas.addChild(halo)
            halos.append(halo)

            if let marca = Tema.marcador3D(i, tamanho: t) {
                marca.position += p
                camadaMarcas.addChild(marca)
            }
            if Tema.mostrarNumeroNaCena {
                let numero = rotulo3D("\(i + 1)", tamanho: 0.3, cor: Paleta.texto)
                numero.position = p + [0, t.y / 2 + 0.25, 0.05]
                camadaMarcas.addChild(numero)
            }
        }
        posicionarLeitor(em: 0, duracao: 0)
    }

    // MARK: Aplicar um quadro

    private func aplicar(_ q: Quadro, grafo g: Grafo, velocidade: Double) {
        tarefaPercurso?.cancel()
        if montado { desmontar() }

        if Tema.cenaSoComRotaEncontrada {
            // Modo "barbante": a descoberta aparece só no grafo lateral. Na cena, nenhuma ligação
            // até a rota ser percorrida; cada trecho ganha um barbante quando o leitor passa.
            for k in arcos.keys { definir(k, .oculto) }
            for r in rotulosPeso.values { r.isEnabled = false }
            camadaFios.children.removeAll()
            for i in halos.indices {
                halos[i].isEnabled = i == 0
                if i == 0 { halos[i].model?.materials = [materialHalo(Paleta.inicioDestaque, 0.22)] }
            }
        } else {
            var papel: [Aresta: PapelArco] = [:]
            for (k, arco) in arcos { papel[k] = arco.real ? .normal : (q.mostrarProibidos ? .proibido : .oculto) }
            for a in q.arestasArvore { papel[a] = .arvore }
            for a in q.arestasCandidatas { papel[a] = .candidata }
            for (u, v) in pares(q.rotaComparacao) where u != v { papel[Aresta(u, v)] = .comparacao }
            for (u, v) in pares(q.rotaPrincipal) where u != v {
                papel[Aresta(u, v)] = g.existeAresta(u, v) ? (q.percorrerRota ? .pendente : .principal) : .proibidoUsado
            }
            for (k, p) in papel { definir(k, p) }

            for i in halos.indices {
                var p: PapelNo = i == 0 ? .inicio : .normal
                if q.nosVisitados.contains(i) && i != 0 { p = .visitado }
                if q.nosCandidatos.contains(i) { p = .candidato }
                if q.noAtual == i { p = .atual }
                if q.noTravado == i { p = .travado }
                switch p {
                case .atual: halos[i].isEnabled = true; halos[i].model?.materials = [materialHalo(.white, 0.35)]
                case .candidato: halos[i].isEnabled = true; halos[i].model?.materials = [materialHalo(Paleta.candidata, 0.4)]
                case .travado: halos[i].isEnabled = true; halos[i].model?.materials = [materialHalo(Paleta.proibido, 0.5)]
                case .visitado: halos[i].isEnabled = true; halos[i].model?.materials = [materialHalo(Paleta.principal, 0.22)]
                case .inicio: halos[i].isEnabled = true; halos[i].model?.materials = [materialHalo(Paleta.inicioDestaque, 0.22)]
                case .normal: halos[i].isEnabled = false
                }
            }
        }

        // No modo barbante, só a sequência ENCONTRADA (quadro final) é percorrida e amarrada na cena.
        let percorrerNaCena = q.percorrerRota && q.rotaPrincipal.count > 1
            && (!Tema.cenaSoComRotaEncontrada || q.montarAoFinal)
        if percorrerNaCena {
            let passo = ModeloSimulacao.tempoPorGiro(q, velocidade: velocidade)
            let rota = q.rotaPrincipal
            posicionarLeitor(em: rota[0], duracao: 0.25)
            tarefaPercurso = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(0.3))
                for k in 1..<rota.count {
                    guard let self, !Task.isCancelled else { return }
                    self.posicionarLeitor(em: rota[k], duracao: passo * 0.9)
                    try? await Task.sleep(for: .seconds(passo))
                    guard !Task.isCancelled else { return }
                    if rota[k - 1] != rota[k] {
                        let aresta = Aresta(rota[k - 1], rota[k])
                        if Tema.cenaSoComRotaEncontrada {
                            self.amarrar(rota[k - 1], rota[k], duracao: min(0.4, passo * 0.8))
                        } else {
                            self.definir(aresta, .principal)
                            self.rotulosPeso[aresta]?.isEnabled = true
                        }
                        if Tema.cenaSoComRotaEncontrada, self.halos.indices.contains(rota[k]) {
                            self.halos[rota[k]].isEnabled = true
                            self.halos[rota[k]].model?.materials = [self.materialHalo(Paleta.principal, 0.18)]
                        }
                    }
                }
                guard let self, !Task.isCancelled else { return }
                let sequencia = unicos(rota)
                if q.montarAoFinal && sequencia.count == self.pecas.count {
                    try? await Task.sleep(for: .seconds(0.4))
                    guard !Task.isCancelled else { return }
                    self.montar(sequencia)
                }
            }
        } else if let alvo = q.apontarPara {
            posicionarLeitor(em: alvo, duracao: 0.5 / velocidade)
        }
    }

    // MARK: Barbante (fio torcido que cede com a gravidade, de tachinha a tachinha)

    /// Pontos do fio entre a e b: curva que cede no meio (catenária aproximada) e se afasta do quadro.
    private func curvaFio(_ a: SIMD3<Float>, _ b: SIMD3<Float>, segmentos: Int = 28) -> [SIMD3<Float>] {
        let comprimento = simd_length(b - a)
        let flecha = 0.06 + comprimento * 0.045
        return (0...segmentos).map { i in
            let t = Float(i) / Float(segmentos)
            let c = 4 * t * (1 - t)
            return a + (b - a) * t + SIMD3<Float>(0, -flecha * c, 0.04 * c)
        }
    }

    /// Amarra um barbante da tachinha de u até a de v, esticando aos poucos, e pendura a etiqueta do peso.
    private func amarrar(_ u: Int, _ v: Int, duracao: Double) {
        guard pecas.indices.contains(u), pecas.indices.contains(v) else { return }
        let a = posicoes[u] + Tema.pontoAmarra(tamanhos[u])
        let b = posicoes[v] + Tema.pontoAmarra(tamanhos[v])
        let pontos = curvaFio(a, b)
        guard let inicial = malhaFio(Array(pontos.prefix(2)), raio: Tema.raioBarbante) else { return }
        let fio = ModelEntity(mesh: inicial, materials: [Tema.materialBarbante()])
        camadaFios.addChild(fio)
        let peso = grafoAtual?.peso(u, v)
        let etapas = 7
        Task { @MainActor [weak self] in
            for e in 1...etapas {
                let n = max(2, Int(Float(pontos.count) * Float(e) / Float(etapas)))
                if let malha = self?.malhaFio(Array(pontos.prefix(n)), raio: Tema.raioBarbante) {
                    fio.model?.mesh = malha
                }
                try? await Task.sleep(for: .seconds(duracao / Double(etapas)))
            }
            guard let self, fio.parent != nil, let peso else { return }
            let etiqueta = Tema.etiquetaPeso(peso)
            etiqueta.position = pontos[pontos.count / 2] + [0, -0.16, 0.03]
            self.camadaFios.addChild(etiqueta)
        }
    }

    /// Tubo ao longo de uma polilinha, com sulcos em espiral (aparência de fio torcido).
    private func malhaFio(_ pontos: [SIMD3<Float>], raio: Float, lados: Int = 8) -> MeshResource? {
        guard pontos.count >= 2 else { return nil }
        var vertices: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        var acumulado: Float = 0
        var normalAnterior = SIMD3<Float>(0, 0, 1)
        for i in pontos.indices {
            let p = pontos[i]
            if i > 0 { acumulado += simd_length(p - pontos[i - 1]) }
            let tangente = simd_normalize(pontos[min(i + 1, pontos.count - 1)] - pontos[max(i - 1, 0)])
            var n1 = simd_cross(tangente, simd_cross(normalAnterior, tangente))
            if simd_length(n1) < 1e-4 { n1 = simd_cross(tangente, [1, 0, 0]) }
            n1 = simd_normalize(n1)
            normalAnterior = n1
            let n2 = simd_normalize(simd_cross(tangente, n1))
            for k in 0..<lados {
                let ang = Float(k) / Float(lados) * 2 * .pi
                // dois fios torcidos: o raio oscila em espiral ao longo do comprimento
                let r = raio * (1 + 0.28 * cos(2 * ang + acumulado * 38))
                vertices.append(p + r * (cos(ang) * n1 + sin(ang) * n2))
            }
        }
        for i in 0..<(pontos.count - 1) {
            for k in 0..<lados {
                let a0 = UInt32(i * lados + k), a1 = UInt32(i * lados + (k + 1) % lados)
                let b0 = UInt32((i + 1) * lados + k), b1 = UInt32((i + 1) * lados + (k + 1) % lados)
                indices += [a0, b0, a1, a1, b0, b1]
            }
        }
        var d = MeshDescriptor(name: "fio")
        d.positions = MeshBuffers.Positions(vertices)
        d.primitives = .triangles(indices)
        return try? MeshResource.generate(from: [d])
    }

    // MARK: Remontagem (página sobre a mesa / contig de DNA)

    /// Move as peças, na ordem da sequência, para formar o resultado montado no centro da cena.
    private func montar(_ sequencia: [Int]) {
        guard !sequencia.isEmpty else { return }
        montado = true
        camadaGrafo.isEnabled = false
        camadaMarcas.isEnabled = false
        let passos = sequencia.map { Tema.passoMontagem(tamanhos[$0]) }
        let larguraTotal = passos.reduce(0, +)
        let escala = min(Tema.escalaMaximaMontagem, Tema.larguraMontagem / max(larguraTotal, 0.01))
        var x = -larguraTotal * escala / 2
        for v in sequencia {
            let passo = Tema.passoMontagem(tamanhos[v]) * escala
            var t = Transform()
            t.scale = .init(repeating: escala)
            t.rotation = Tema.rotacaoMontada
            t.translation = [x + passo / 2, Tema.alturaMontagem, 0.9]
            pecas[v].move(to: t, relativeTo: conteudo, duration: 1.2, timingFunction: .easeInOut)
            x += passo
        }
        var tl = leitor.transform
        tl.translation = [0, Tema.alturaMontagem - 2.6, 1.2]
        leitor.move(to: tl, relativeTo: leitor.parent, duration: 1.0, timingFunction: .easeInOut)
    }

    private func desmontar() {
        montado = false
        camadaGrafo.isEnabled = true
        camadaMarcas.isEnabled = true
        for (i, p) in pecas.enumerated() {
            p.move(to: transformOriginal[i], relativeTo: conteudo, duration: 0.6, timingFunction: .easeInOut)
        }
    }

    private func definir(_ a: Aresta, _ p: PapelArco) {
        guard let arco = arcos[a] else { return }
        let grosso = [.principal, .comparacao, .proibidoUsado, .candidata].contains(p)
        arco.fino.isEnabled = p != .oculto && !grosso
        arco.grosso.isEnabled = grosso
        if grosso { arco.grosso.model?.materials = [materialArco(p)] } else { arco.fino.model?.materials = [materialArco(p)] }
    }

    private func posicionarLeitor(em v: Int, duracao: Double) {
        guard posicoes.indices.contains(v) else { return }
        var t = leitor.transform
        t.translation = posicoes[v] + [0, 0, 0.45]
        if duracao <= 0 {
            leitor.transform = t
        } else {
            leitor.move(to: t, relativeTo: leitor.parent, duration: duracao, timingFunction: .easeInOut)
        }
    }

    // MARK: Materiais

    private var cacheMateriais: [String: UnlitMaterial] = [:]

    private func unlit(_ cor: NSColor, _ alfa: Float, chave: String) -> UnlitMaterial {
        if let m = cacheMateriais[chave] { return m }
        var m = UnlitMaterial(color: cor)
        if alfa < 1 { m.blending = .transparent(opacity: .init(floatLiteral: alfa)) }
        m.faceCulling = .none
        cacheMateriais[chave] = m
        return m
    }

    private func materialArco(_ p: PapelArco) -> UnlitMaterial {
        switch p {
        case .oculto, .normal: unlit(Paleta.aresta, Tema.alfaAresta, chave: "a.normal")
        case .proibido: unlit(Paleta.proibido, 0.5, chave: "a.proibido")
        case .arvore: unlit(Paleta.arvore, 1, chave: "a.arvore")
        case .candidata: unlit(Paleta.candidata, 0.9, chave: "a.candidata")
        case .comparacao: unlit(Paleta.comparacao, 0.85, chave: "a.comparacao")
        case .pendente: unlit(Tema.corRota3D, 0.3, chave: "a.pendente")
        case .principal: unlit(Tema.corRota3D, 1, chave: "a.principal")
        case .proibidoUsado: unlit(Paleta.proibido, 1, chave: "a.proibidoUsado")
        }
    }

    private func materialHalo(_ cor: NSColor, _ alfa: Float) -> UnlitMaterial {
        unlit(cor, alfa, chave: "h.\(cor.description).\(alfa)")
    }

    // MARK: Geometria auxiliar

    private func pares(_ r: [Int]) -> [(Int, Int)] {
        r.count < 2 ? [] : (0..<(r.count - 1)).map { (r[$0], r[$0 + 1]) }
    }

    private func rotulo3D(_ s: String, tamanho: CGFloat, cor: NSColor) -> Entity {
        let malha = MeshResource.generateText(
            s, extrusionDepth: 0.004,
            font: .systemFont(ofSize: tamanho, weight: .bold),
            containerFrame: .zero, alignment: .center, lineBreakMode: .byClipping)
        let texto = ModelEntity(mesh: malha, materials: [UnlitMaterial(color: cor)])
        texto.position = -malha.bounds.center
        let pai = Entity()
        pai.addChild(texto)
        return pai
    }

    /// Tubo reto entre a e b.
    private func malhaTubo(_ a: SIMD3<Float>, _ b: SIMD3<Float>, raio: Float, lados: Int = 8) -> MeshResource? {
        let eixo = b - a
        guard simd_length(eixo) > 1e-4 else { return nil }
        let t = simd_normalize(eixo)
        let aux: SIMD3<Float> = abs(t.z) < 0.9 ? [0, 0, 1] : [1, 0, 0]
        let n1 = simd_normalize(simd_cross(t, aux))
        let n2 = simd_normalize(simd_cross(t, n1))
        var vertices: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        for p in [a, b] {
            for k in 0..<lados {
                let ang = Float(k) / Float(lados) * 2 * .pi
                vertices.append(p + raio * (cos(ang) * n1 + sin(ang) * n2))
            }
        }
        for k in 0..<lados {
            let a0 = UInt32(k), a1 = UInt32((k + 1) % lados)
            let b0 = UInt32(lados + k), b1 = UInt32(lados + (k + 1) % lados)
            indices += [a0, b0, a1, a1, b0, b1]
        }
        var d = MeshDescriptor(name: "tubo")
        d.positions = MeshBuffers.Positions(vertices)
        d.primitives = .triangles(indices)
        return try? MeshResource.generate(from: [d])
    }
}

// MARK: - Utilidades compartilhadas com os temas

/// Gerador pseudoaleatório simples (resultado sempre igual entre execuções).
struct GeradorDeterministico {
    private var estado: UInt64
    init(semente: UInt64) { estado = semente }
    mutating func proximo() -> Float {
        estado = estado &* 6364136223846793005 &+ 1442695040888963407
        return Float(estado >> 40) / Float(1 << 24)
    }
}

/// Rotação contínua (ECS do RealityKit).
struct GiroComponent: Component {
    var velocidade: Float
}

final class GiroSystem: System {
    static let consulta = EntityQuery(where: .has(GiroComponent.self))

    init(scene: RealityKit.Scene) {}

    func update(context: SceneUpdateContext) {
        let dt = Float(context.deltaTime)
        for e in context.entities(matching: Self.consulta, updatingSystemWhen: .rendering) {
            guard let g = e.components[GiroComponent.self] else { continue }
            e.orientation = simd_quatf(angle: g.velocidade * dt, axis: [0, 1, 0]) * e.orientation
        }
    }
}
