import SwiftUI
import AppKit
import RealityKit
import MontagemCore

// MARK: - Tema: reconstrução de documentos triturados (perícia forense)

enum Tema {
    static let nomeApp = "Perícia: Documentos Triturados"
    static let tituloArtigo = "Reconstrução exata de documentos triturados com Held-Karp"
    static let tituloMontagem = "Página reconstruída"
    static let simbolo = "doc.text.magnifyingglass"

    static let vocabulario = Vocabulario(
        peca: "tira", pecas: "tiras", feminino: true,
        produto: "a página",
        significadoCusto: "a dissimilaridade entre a borda direita de uma tira e a borda esquerda da outra (bordas parecidas = menor custo)",
        significadoIncompativel: "as bordas não combinam: cor do papel, linhas de texto e fibras não batem",
        motivoInicio: "A tira 1 tem a margem esquerda da página, então toda sequência começa nela.",
        objetivo: "restaurar a página")

    static let amareloEvidencia = NSColor(red: 1.0, green: 0.8, blue: 0.1, alpha: 1)

    // MARK: Identidade da interface: quadro de investigação

    static let corRota = NSColor(red: 0.15, green: 0.42, blue: 1.0, alpha: 1)      // azul de luz forense
    static let corFundo2D = NSColor(red: 0.78, green: 0.63, blue: 0.44, alpha: 1)  // cortiça
    static let corAresta = NSColor(red: 0.72, green: 0.07, blue: 0.07, alpha: 1)   // barbante vermelho
    static let alfaAresta: Float = 0.95
    static let corContornoNo = NSColor(red: 0.3, green: 0.2, blue: 0.12, alpha: 1)
    static let corTexto = NSColor(red: 0.1, green: 0.07, blue: 0.05, alpha: 1)
    static let corCandidata = NSColor(red: 0.45, green: 0.9, blue: 0.15, alpha: 1)
    static let corProibido = NSColor(red: 0.58, green: 0.2, blue: 0.9, alpha: 1)
    // MARK: Modo barbante e aviso de falha

    /// Na cena, nenhuma ligação até a sequência ser encontrada; a lupa amarra um barbante a cada trecho.
    static let cenaSoComRotaEncontrada = true
    /// Barbante vermelho da sequência encontrada.
    static let corRota3D = NSColor(red: 0.8, green: 0.05, blue: 0.05, alpha: 1)
    static let tituloFalha = "LAUDO INCONCLUSIVO"
    static let seloFalha = "INCONCLUSIVO"
    static let simboloFalha = "xmark.seal.fill"

    static let tintaVidro = Color(red: 0.55, green: 0.42, blue: 0.2).opacity(0.14)
    static let tituloGrafo = "Mapa de compatibilidade das bordas"
    static let nomeLaboratorio = "Sala de investigação"
    static let tituloSecaoLateral = "Evidências · Caso 1123/2026"
    static let nosQuadrados = true
    static let mostrarNumeroNaCena = false
    static func fonte(_ tamanho: CGFloat, peso: Font.Weight = .regular) -> Font {
        Font.custom("American Typewriter", size: tamanho).weight(peso)
    }

    // MARK: Cena: quadro de cortiça numa sala de investigação

    /// Área ocupada pelo grafo na cena.
    static let larguraGrafo: Float = 11.5
    static let alturaGrafo: Float = 8.2
    /// Quadro na parede, de frente para a câmera.
    static let inclinacaoCena: Float = 0

    @MainActor
    static func montarAmbiente(raiz: Entity, pivo: Entity, distancia: Float) {
        // A sala de investigação em volta do quadro
        montarSala(pivo)
        montarMobilia(pivo)

        // Cortiça
        let largura: Float = 13.6, altura: Float = 9.6
        if let img = texturaCortica(), let tex = try? TextureResource(image: img, options: .init(semantic: .color)) {
            var m = PhysicallyBasedMaterial()
            m.baseColor = .init(tint: .white, texture: .init(tex))
            m.roughness = .init(floatLiteral: 0.95)
            m.emissiveColor = .init(color: .white, texture: .init(tex))
            m.emissiveIntensity = 0.35
            let cortica = ModelEntity(mesh: .generatePlane(width: largura, height: altura), materials: [m])
            cortica.position = [0, 0, -0.35]
            pivo.addChild(cortica)
        }
        // Moldura de madeira
        var madeira = PhysicallyBasedMaterial()
        if let img = texturaMadeira(), let tex = try? TextureResource(image: img, options: .init(semantic: .color)) {
            madeira.baseColor = .init(tint: .white, texture: .init(tex))
            madeira.emissiveColor = .init(color: .white, texture: .init(tex))
            madeira.emissiveIntensity = 0.25
        }
        madeira.roughness = .init(floatLiteral: 0.55)
        let e: Float = 0.38
        let partes: [(SIMD3<Float>, SIMD3<Float>)] = [
            ([0, altura / 2 + e / 2, -0.25], [largura + 2 * e, e, 0.28]),
            ([0, -altura / 2 - e / 2, -0.25], [largura + 2 * e, e, 0.28]),
            ([-largura / 2 - e / 2, 0, -0.25], [e, altura, 0.28]),
            ([largura / 2 + e / 2, 0, -0.25], [e, altura, 0.28])
        ]
        for (pos, tam) in partes {
            let ripa = ModelEntity(mesh: .generateBox(size: tam, cornerRadius: 0.03), materials: [madeira])
            ripa.position = pos
            pivo.addChild(ripa)
        }

        // Itens presos ao quadro: ficha do caso, fotos e um post-it
        pivo.addChild(ficha(texto: "CASO 1123/2026 · DOCUMENTO TRITURADO", em: [-4.6, 4.42, -0.3], largura: 4.2, angulo: -0.02))
        pivo.addChild(polaroide(em: [6.15, 4.05, -0.3], angulo: 0.12))
        pivo.addChild(polaroide(em: [-6.2, -4.0, -0.3], angulo: -0.1))
        pivo.addChild(postIt(em: [6.15, -3.95, -0.3], angulo: -0.08))

    }

    @MainActor
    static func tachinha(_ cor: NSColor = NSColor(red: 0.85, green: 0.1, blue: 0.1, alpha: 1)) -> Entity {
        let e = Entity()
        let cabeca = ModelEntity(mesh: .generateSphere(radius: 0.075), materials: [SimpleMaterial(color: cor, roughness: 0.2, isMetallic: false)])
        cabeca.position = [0, 0, 0.09]
        let base = ModelEntity(mesh: .generateCylinder(height: 0.06, radius: 0.05), materials: [SimpleMaterial(color: cor, roughness: 0.25, isMetallic: false)])
        base.orientation = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        base.position = [0, 0, 0.03]
        e.addChild(cabeca)
        e.addChild(base)
        return e
    }

    @MainActor
    static func texto3D(_ s: String, tamanho: CGFloat, cor: NSColor) -> ModelEntity {
        let malha = MeshResource.generateText(s, extrusionDepth: 0.003,
                                              font: .systemFont(ofSize: tamanho, weight: .bold),
                                              containerFrame: .zero, alignment: .center, lineBreakMode: .byClipping)
        let e = ModelEntity(mesh: malha, materials: [UnlitMaterial(color: cor)])
        e.position = -malha.bounds.center
        return e
    }

    @MainActor
    static func ficha(texto: String, em pos: SIMD3<Float>, largura: Float, angulo: Float) -> Entity {
        let e = Entity()
        let papel = ModelEntity(mesh: .generatePlane(width: largura, height: 0.5), materials: [UnlitMaterial(color: NSColor(white: 0.96, alpha: 1))])
        e.addChild(papel)
        let t = texto3D(texto, tamanho: 0.2, cor: NSColor(red: 0.12, green: 0.15, blue: 0.3, alpha: 1))
        t.position += [0, 0, 0.01]
        e.addChild(t)
        let pino = tachinha()
        pino.position = [0, 0.12, 0]
        e.addChild(pino)
        e.position = pos
        e.orientation = simd_quatf(angle: angulo, axis: [0, 0, 1])
        return e
    }

    @MainActor
    static func polaroide(em pos: SIMD3<Float>, angulo: Float) -> Entity {
        let e = Entity()
        e.addChild(ModelEntity(mesh: .generatePlane(width: 0.95, height: 1.1), materials: [UnlitMaterial(color: NSColor(white: 0.95, alpha: 1))]))
        let foto = ModelEntity(mesh: .generatePlane(width: 0.8, height: 0.8), materials: [UnlitMaterial(color: NSColor(red: 0.25, green: 0.27, blue: 0.3, alpha: 1))])
        foto.position = [0, 0.08, 0.005]
        e.addChild(foto)
        // silhueta da fragmentadora
        let maquina = ModelEntity(mesh: .generatePlane(width: 0.4, height: 0.3), materials: [UnlitMaterial(color: NSColor(red: 0.12, green: 0.12, blue: 0.14, alpha: 1))])
        maquina.position = [0, 0, 0.01]
        e.addChild(maquina)
        let pino = tachinha(NSColor(red: 0.1, green: 0.35, blue: 0.85, alpha: 1))
        pino.position = [0, 0.45, 0]
        e.addChild(pino)
        e.position = pos
        e.orientation = simd_quatf(angle: angulo, axis: [0, 0, 1])
        return e
    }

    @MainActor
    static func postIt(em pos: SIMD3<Float>, angulo: Float) -> Entity {
        let e = Entity()
        e.addChild(ModelEntity(mesh: .generatePlane(width: 0.9, height: 0.9), materials: [UnlitMaterial(color: NSColor(red: 1.0, green: 0.9, blue: 0.35, alpha: 1))]))
        let t = texto3D("ordem\ndas tiras?", tamanho: 0.14, cor: NSColor(red: 0.15, green: 0.15, blue: 0.5, alpha: 1))
        t.position += [0, 0, 0.01]
        e.addChild(t)
        e.position = pos
        e.orientation = simd_quatf(angle: angulo, axis: [0, 0, 1])
        return e
    }

    // MARK: Câmera, luz e barbante

    /// Câmera um pouco recuada e à direita, como alguém de pé na sala olhando o quadro.
    static let cameraPosicao: SIMD3<Float> = [2.6, 0.9, 4.2]
    static let cameraAlvo: SIMD3<Float> = [0.2, 0.15, -10]
    static let intensidadeLuzGeral: Float = 1400

    /// Ponto onde o barbante é amarrado: a tachinha da etiqueta, acima da tira.
    static func pontoAmarra(_ tamanho: SIMD2<Float>) -> SIMD3<Float> { [0, tamanho.y / 2 + 0.33, 0.13] }
    static let raioBarbante: Float = 0.022

    @MainActor
    static func materialBarbante() -> RealityKit.Material {
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: NSColor(red: 0.72, green: 0.04, blue: 0.05, alpha: 1))
        m.roughness = .init(floatLiteral: 0.95)
        m.metallic = .init(floatLiteral: 0)
        m.emissiveColor = .init(color: NSColor(red: 0.5, green: 0.02, blue: 0.03, alpha: 1))
        m.emissiveIntensity = 0.35
        return m
    }

    /// Etiqueta de papel com o peso, pendurada no barbante.
    @MainActor
    static func etiquetaPeso(_ peso: Int) -> Entity {
        let e = Entity()
        let papel = ModelEntity(mesh: .generatePlane(width: 0.36, height: 0.22, cornerRadius: 0.02),
                                materials: [SimpleMaterial(color: NSColor(red: 0.97, green: 0.95, blue: 0.88, alpha: 1), roughness: 0.9, isMetallic: false)])
        e.addChild(papel)
        let t = texto3D("\(peso)", tamanho: 0.15, cor: NSColor(red: 0.1, green: 0.1, blue: 0.2, alpha: 1))
        t.position += [0, 0, 0.006]
        e.addChild(t)
        e.orientation = simd_quatf(angle: Float((peso * 7) % 9 - 4) * 0.03, axis: [0, 0, 1])
        return e
    }

    // MARK: Sala

    @MainActor
    static func pbr(_ cor: NSColor, rugosidade: Float = 0.7, metalico: Bool = false) -> SimpleMaterial {
        SimpleMaterial(color: cor, roughness: .init(floatLiteral: rugosidade), isMetallic: metalico)
    }

    @MainActor
    static func caixa(_ tamanho: SIMD3<Float>, _ pos: SIMD3<Float>, _ m: RealityKit.Material, canto: Float = 0.02) -> ModelEntity {
        let e = ModelEntity(mesh: .generateBox(size: tamanho, cornerRadius: canto), materials: [m])
        e.position = pos
        return e
    }

    @MainActor
    static func materialTextura(_ img: CGImage?, emissao: Float, rugosidade: Float = 0.8) -> RealityKit.Material {
        guard let img, let tex = try? TextureResource(image: img, options: .init(semantic: .color)) else {
            return SimpleMaterial(color: .gray, roughness: 0.8, isMetallic: false)
        }
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: .white, texture: .init(tex))
        m.roughness = .init(floatLiteral: rugosidade)
        m.emissiveColor = .init(color: .white, texture: .init(tex))
        m.emissiveIntensity = emissao
        return m
    }

    static let pisoY: Float = -6.6
    static let tetoY: Float = 7.6
    static let paredeX: Float = 17
    static let fundoZ: Float = -0.5

    /// Paredes, piso, teto, rodapé e janela com persiana (coordenadas do quadro: centro em 0, parede em z = −0,5).
    @MainActor
    static func montarSala(_ pivo: Entity) {
        let parede = materialTextura(texturaParede(), emissao: 0.18, rugosidade: 0.9)
        let profundidade: Float = 20
        let altura = tetoY - pisoY
        let meioY = (tetoY + pisoY) / 2

        let fundo = ModelEntity(mesh: .generatePlane(width: paredeX * 2, height: altura), materials: [parede])
        fundo.position = [0, meioY, fundoZ]
        pivo.addChild(fundo)

        for lado in [Float(-1), 1] {
            let p = ModelEntity(mesh: .generatePlane(width: profundidade, height: altura), materials: [parede])
            p.orientation = simd_quatf(angle: -lado * .pi / 2, axis: [0, 1, 0])
            p.position = [lado * paredeX, meioY, fundoZ + profundidade / 2]
            pivo.addChild(p)
        }

        let piso = ModelEntity(mesh: .generatePlane(width: paredeX * 2, depth: profundidade),
                               materials: [materialTextura(texturaPiso(), emissao: 0.12, rugosidade: 0.6)])
        piso.position = [0, pisoY, fundoZ + profundidade / 2]
        pivo.addChild(piso)

        let teto = ModelEntity(mesh: .generatePlane(width: paredeX * 2, depth: profundidade),
                               materials: [pbr(NSColor(white: 0.32, alpha: 1), rugosidade: 0.95)])
        teto.orientation = simd_quatf(angle: .pi, axis: [1, 0, 0])
        teto.position = [0, tetoY, fundoZ + profundidade / 2]
        pivo.addChild(teto)

        // Rodapé
        let rodape = pbr(NSColor(red: 0.18, green: 0.12, blue: 0.08, alpha: 1), rugosidade: 0.5)
        pivo.addChild(caixa([paredeX * 2, 0.45, 0.08], [0, pisoY + 0.22, fundoZ + 0.04], rodape, canto: 0))

        // Janela com persiana na parede do fundo, à direita do quadro: luz fria de fim de tarde
        let janela = Entity()
        var ceu = UnlitMaterial(color: NSColor(red: 0.72, green: 0.82, blue: 0.95, alpha: 1))
        ceu.faceCulling = .none
        let vidro = ModelEntity(mesh: .generatePlane(width: 5.2, height: 4.2), materials: [ceu])
        janela.addChild(vidro)
        let caixilho = pbr(NSColor(white: 0.85, alpha: 1), rugosidade: 0.4)
        for (tam, pos) in [([5.6, 0.2, 0.15], [0, 2.2, 0.05]), ([5.6, 0.2, 0.15], [0, -2.2, 0.05]),
                           ([0.2, 4.6, 0.15], [-2.7, 0, 0.05]), ([0.2, 4.6, 0.15], [2.7, 0, 0.05])] as [(SIMD3<Float>, SIMD3<Float>)] {
            janela.addChild(caixa(tam, pos, caixilho, canto: 0.01))
        }
        let lamina = pbr(NSColor(red: 0.86, green: 0.8, blue: 0.68, alpha: 1), rugosidade: 0.6)
        for i in 0..<16 {
            let l = caixa([5.2, 0.17, 0.02], [0, 2.0 - Float(i) * 0.26, 0.12], lamina, canto: 0.005)
            l.orientation = simd_quatf(angle: 0.55, axis: [1, 0, 0])
            janela.addChild(l)
        }
        janela.position = [11.4, 1.6, fundoZ + 0.03]
        pivo.addChild(janela)
        let luzJanela = PointLight()
        luzJanela.light.color = NSColor(red: 0.75, green: 0.85, blue: 1.0, alpha: 1)
        luzJanela.light.intensity = 40_000
        luzJanela.light.attenuationRadius = 22
        luzJanela.position = [11.4, 1.6, 2.0]
        pivo.addChild(luzJanela)
    }

    /// Mesa do perito, arquivo de aço, fragmentadora com cesto e luminária pendente.
    @MainActor
    static func montarMobilia(_ pivo: Entity) {
        // Luminária pendente sobre o quadro
        let fioTeto = ModelEntity(mesh: .generateCylinder(height: 1.8, radius: 0.025), materials: [pbr(.black)])
        fioTeto.position = [0, tetoY - 0.9, 3.2]
        pivo.addChild(fioTeto)
        let cupula = ModelEntity(mesh: .generateCone(height: 0.9, radius: 1.0),
                                 materials: [pbr(NSColor(red: 0.12, green: 0.28, blue: 0.2, alpha: 1), rugosidade: 0.3, metalico: true)])
        cupula.position = [0, tetoY - 2.2, 3.2]
        pivo.addChild(cupula)
        let lampada = ModelEntity(mesh: .generateSphere(radius: 0.22), materials: [UnlitMaterial(color: NSColor(red: 1, green: 0.93, blue: 0.75, alpha: 1))])
        lampada.position = [0, tetoY - 2.7, 3.2]
        pivo.addChild(lampada)
        let luz = PointLight()
        luz.light.color = NSColor(red: 1.0, green: 0.88, blue: 0.7, alpha: 1)
        luz.light.intensity = 110_000
        luz.light.attenuationRadius = 26
        luz.position = [0, tetoY - 2.9, 3.2]
        pivo.addChild(luz)

        // Mesa do perito (à direita, à frente do quadro)
        let madeiraMesa = materialTextura(texturaMadeira(), emissao: 0.1, rugosidade: 0.5)
        let tampoY: Float = -3.4
        let mesa = Entity()
        mesa.addChild(caixa([6.2, 0.18, 2.8], [0, tampoY, 0], madeiraMesa))
        let pe = pbr(NSColor(red: 0.2, green: 0.13, blue: 0.08, alpha: 1))
        for (x, z) in [(Float(-2.9), Float(-1.2)), (2.9, -1.2), (-2.9, 1.2), (2.9, 1.2)] {
            mesa.addChild(caixa([0.18, tampoY - pisoY, 0.18], [x, (tampoY + pisoY) / 2, z], pe))
        }
        // pastas do caso
        for (i, cor) in [NSColor(red: 0.85, green: 0.72, blue: 0.45, alpha: 1), NSColor(red: 0.55, green: 0.15, blue: 0.12, alpha: 1),
                         NSColor(red: 0.2, green: 0.3, blue: 0.5, alpha: 1)].enumerated() {
            let pasta = caixa([1.7, 0.07, 1.15], [-1.6 + Float(i) * 0.05, tampoY + 0.13 + Float(i) * 0.08, 0.2 - Float(i) * 0.04], pbr(cor, rugosidade: 0.8))
            pasta.orientation = simd_quatf(angle: Float(i) * 0.12 - 0.1, axis: [0, 1, 0])
            mesa.addChild(pasta)
        }
        // caneca
        let caneca = ModelEntity(mesh: .generateCylinder(height: 0.45, radius: 0.22), materials: [pbr(NSColor(white: 0.92, alpha: 1), rugosidade: 0.3)])
        caneca.position = [1.9, tampoY + 0.32, 0.7]
        mesa.addChild(caneca)
        let cafe = ModelEntity(mesh: .generateCylinder(height: 0.01, radius: 0.19), materials: [pbr(NSColor(red: 0.2, green: 0.1, blue: 0.05, alpha: 1), rugosidade: 0.1)])
        cafe.position = [1.9, tampoY + 0.5, 0.7]
        mesa.addChild(cafe)
        // tiras soltas que ainda não foram analisadas
        var rng = GeradorDeterministico(semente: 77)
        let papel = pbr(NSColor(red: 0.95, green: 0.92, blue: 0.84, alpha: 1), rugosidade: 0.9)
        for _ in 0..<26 {
            let tira = caixa([0.09, 0.005, 0.9], [0.4 + (rng.proximo() - 0.5) * 1.6, tampoY + 0.1 + rng.proximo() * 0.02, (rng.proximo() - 0.5) * 1.4], papel, canto: 0)
            tira.orientation = simd_quatf(angle: (rng.proximo() - 0.5) * 2.4, axis: [0, 1, 0])
            mesa.addChild(tira)
        }
        // luminária de mesa
        let metal = pbr(NSColor(white: 0.15, alpha: 1), rugosidade: 0.35, metalico: true)
        let base = ModelEntity(mesh: .generateCylinder(height: 0.08, radius: 0.35), materials: [metal])
        base.position = [2.4, tampoY + 0.13, -0.8]
        mesa.addChild(base)
        let haste = ModelEntity(mesh: .generateCylinder(height: 1.7, radius: 0.04), materials: [metal])
        haste.orientation = simd_quatf(angle: -0.35, axis: [0, 0, 1])
        haste.position = [2.7, tampoY + 0.95, -0.8]
        mesa.addChild(haste)
        let abajur = ModelEntity(mesh: .generateCone(height: 0.5, radius: 0.38), materials: [metal])
        abajur.orientation = simd_quatf(angle: 2.4, axis: [0, 0, 1])
        abajur.position = [3.0, tampoY + 1.75, -0.8]
        mesa.addChild(abajur)
        let luzMesa = PointLight()
        luzMesa.light.color = NSColor(red: 1.0, green: 0.85, blue: 0.6, alpha: 1)
        luzMesa.light.intensity = 9_000
        luzMesa.light.attenuationRadius = 6
        luzMesa.position = [2.8, tampoY + 1.4, -0.8]
        mesa.addChild(luzMesa)
        mesa.position = [7.6, 0, 5.0]
        mesa.orientation = simd_quatf(angle: -0.25, axis: [0, 1, 0])
        pivo.addChild(mesa)

        // Arquivo de aço (à esquerda)
        let aco = pbr(NSColor(red: 0.36, green: 0.42, blue: 0.4, alpha: 1), rugosidade: 0.45, metalico: true)
        let arquivo = Entity()
        let alturaArquivo: Float = 5.0
        arquivo.addChild(caixa([2.4, alturaArquivo, 2.0], [0, pisoY + alturaArquivo / 2, 0], aco, canto: 0.04))
        for g in 0..<4 {
            let y = pisoY + 0.7 + Float(g) * 1.18
            arquivo.addChild(caixa([2.2, 1.05, 0.06], [0, y, 1.02], aco, canto: 0.03))
            arquivo.addChild(caixa([0.6, 0.08, 0.1], [0, y + 0.25, 1.1], pbr(NSColor(white: 0.75, alpha: 1), rugosidade: 0.2, metalico: true)))
            arquivo.addChild(caixa([0.5, 0.18, 0.01], [0, y - 0.05, 1.06], pbr(NSColor(white: 0.95, alpha: 1)), canto: 0))
        }
        arquivo.position = [-9.9, 0, 1.2]
        pivo.addChild(arquivo)

        // Fragmentadora com o cesto cheio de tiras
        let fragmentadora = Entity()
        let plastico = pbr(NSColor(white: 0.12, alpha: 1), rugosidade: 0.5)
        fragmentadora.addChild(caixa([2.0, 2.3, 1.4], [0, pisoY + 1.15, 0], pbr(NSColor(white: 0.22, alpha: 1), rugosidade: 0.6), canto: 0.08))
        fragmentadora.addChild(caixa([2.1, 0.45, 1.5], [0, pisoY + 2.5, 0], plastico, canto: 0.08))
        fragmentadora.addChild(caixa([1.6, 0.04, 0.12], [0, pisoY + 2.73, 0], pbr(.black), canto: 0))
        for i in 0..<9 {
            let t = caixa([0.08, 0.6, 0.004], [-0.7 + Float(i) * 0.17, pisoY + 3.0, 0.02], papel, canto: 0)
            t.orientation = simd_quatf(angle: (Float(i % 3) - 1) * 0.12, axis: [0, 0, 1])
            fragmentadora.addChild(t)
        }
        fragmentadora.position = [-7.4, 0, 6.0]
        fragmentadora.orientation = simd_quatf(angle: 0.3, axis: [0, 1, 0])
        pivo.addChild(fragmentadora)
    }

    /// Piso de tábuas de madeira.
    static func texturaPiso() -> CGImage? {
        let w = 1400, h = 820
        guard let ctx = contexto(w, h) else { return nil }
        var rng = GeradorDeterministico(semente: 41)
        let tabua = 70
        var x = 0
        while x < w {
            let tom = CGFloat(0.85 + rng.proximo() * 0.3)
            ctx.setFillColor(NSColor(red: 0.36 * tom, green: 0.24 * tom, blue: 0.14 * tom, alpha: 1).cgColor)
            ctx.fill(CGRect(x: x, y: 0, width: tabua, height: h))
            for _ in 0..<10 {
                ctx.setStrokeColor(NSColor(red: 0.2, green: 0.12, blue: 0.06, alpha: CGFloat(0.15 + rng.proximo() * 0.25)).cgColor)
                ctx.setLineWidth(CGFloat(0.6 + rng.proximo() * 1.4))
                let gx = CGFloat(x) + CGFloat(rng.proximo()) * CGFloat(tabua)
                ctx.move(to: CGPoint(x: gx, y: 0))
                ctx.addCurve(to: CGPoint(x: gx + CGFloat(rng.proximo() - 0.5) * 10, y: CGFloat(h)),
                             control1: CGPoint(x: gx + 6, y: CGFloat(h) * 0.3), control2: CGPoint(x: gx - 6, y: CGFloat(h) * 0.7))
                ctx.strokePath()
            }
            // emendas das tábuas
            ctx.setFillColor(NSColor(red: 0.1, green: 0.06, blue: 0.03, alpha: 0.9).cgColor)
            ctx.fill(CGRect(x: x, y: 0, width: 2, height: h))
            let emenda = CGFloat(rng.proximo()) * CGFloat(h)
            ctx.fill(CGRect(x: CGFloat(x), y: emenda, width: CGFloat(tabua), height: 2))
            x += tabua
        }
        return ctx.makeImage()
    }

    /// Leitor = lupa do perito.
    @MainActor
    static func criarLeitor() -> Entity {
        let e = Entity()
        let metal = SimpleMaterial(color: NSColor(white: 0.25, alpha: 1), roughness: 0.3, isMetallic: true)
        if let aro = malhaAro(raio: 0.42, espessura: 0.045) {
            e.addChild(ModelEntity(mesh: aro, materials: [metal]))
        }
        var vidro = UnlitMaterial(color: NSColor(red: 0.75, green: 0.9, blue: 1.0, alpha: 1))
        vidro.blending = .transparent(opacity: .init(floatLiteral: 0.16))
        vidro.faceCulling = .none
        let lente = ModelEntity(mesh: .generateCylinder(height: 0.01, radius: 0.41), materials: [vidro])
        lente.orientation = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        e.addChild(lente)
        let cabo = ModelEntity(mesh: .generateCylinder(height: 0.85, radius: 0.055),
                               materials: [SimpleMaterial(color: NSColor(red: 0.12, green: 0.08, blue: 0.05, alpha: 1), roughness: 0.5, isMetallic: false)])
        cabo.orientation = simd_quatf(angle: .pi / 4, axis: [0, 0, 1])
        cabo.position = [0.62, -0.62, 0]
        e.addChild(cabo)
        return e
    }

    /// Etiqueta de evidência (amarela, numerada) presa com tachinha acima da tira.
    @MainActor
    static func marcador3D(_ v: Int, tamanho: SIMD2<Float>) -> Entity? {
        let marca = Entity()
        let etiqueta = ModelEntity(mesh: .generatePlane(width: 0.36, height: 0.26, cornerRadius: 0.03),
                                   materials: [UnlitMaterial(color: amareloEvidencia)])
        marca.addChild(etiqueta)
        let numero = texto3D("\(v + 1)", tamanho: 0.18, cor: .black)
        numero.position += [0, -0.02, 0.01]
        marca.addChild(numero)
        let pino = tachinha()
        pino.position = [0, 0.09, 0]
        marca.addChild(pino)
        marca.position = [0, tamanho.y / 2 + 0.24, 0.03]
        return marca
    }

    // MARK: Remontagem final: as tiras deslizam e formam a página no quadro

    static let rotacaoMontada = simd_quatf(angle: 0, axis: [0, 0, 1])
    static let escalaMaximaMontagem: Float = 2.6
    static let larguraMontagem: Float = 9.5
    static let alturaMontagem: Float = 0.3
    static func passoMontagem(_ t: SIMD2<Float>) -> Float { t.x }

    /// Aro (toro) da lupa.
    @MainActor
    static func malhaAro(raio: Float, espessura: Float, segmentos: Int = 48, lados: Int = 10) -> MeshResource? {
        var pos: [SIMD3<Float>] = []
        var idx: [UInt32] = []
        for i in 0..<segmentos {
            let a = Float(i) / Float(segmentos) * 2 * .pi
            let centro = SIMD3<Float>(cos(a) * raio, sin(a) * raio, 0)
            let radial = simd_normalize(centro)
            for k in 0..<lados {
                let b = Float(k) / Float(lados) * 2 * .pi
                pos.append(centro + espessura * (cos(b) * radial + sin(b) * SIMD3<Float>(0, 0, 1)))
            }
        }
        for i in 0..<segmentos {
            let i2 = (i + 1) % segmentos
            for k in 0..<lados {
                let k2 = (k + 1) % lados
                let a0 = UInt32(i * lados + k), a1 = UInt32(i * lados + k2)
                let b0 = UInt32(i2 * lados + k), b1 = UInt32(i2 * lados + k2)
                idx += [a0, b0, a1, a1, b0, b1]
            }
        }
        var d = MeshDescriptor(name: "aro")
        d.positions = MeshBuffers.Positions(pos)
        d.primitives = .triangles(idx)
        return try? MeshResource.generate(from: [d])
    }

    static func texturaMadeira() -> CGImage? {
        let w = 1024, h = 708
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.setFillColor(NSColor(red: 0.33, green: 0.2, blue: 0.11, alpha: 1).cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        var rng = GeradorDeterministico(semente: 21)
        for _ in 0..<260 {
            let y = CGFloat(rng.proximo()) * CGFloat(h)
            let amp = CGFloat(2 + rng.proximo() * 6)
            let freq = CGFloat(0.004 + rng.proximo() * 0.01)
            let fase = CGFloat(rng.proximo()) * 6
            let escuro = rng.proximo() > 0.5
            ctx.setStrokeColor((escuro ? NSColor(red: 0.2, green: 0.11, blue: 0.05, alpha: 1) : NSColor(red: 0.45, green: 0.29, blue: 0.16, alpha: 1))
                .withAlphaComponent(CGFloat(0.25 + rng.proximo() * 0.4)).cgColor)
            ctx.setLineWidth(CGFloat(0.8 + rng.proximo() * 2.5))
            ctx.move(to: CGPoint(x: 0, y: y))
            var x: CGFloat = 0
            while x <= CGFloat(w) {
                ctx.addLine(to: CGPoint(x: x, y: y + sin(x * freq + fase) * amp))
                x += 8
            }
            ctx.strokePath()
        }
        return ctx.makeImage()
    }

    static func contexto(_ w: Int, _ h: Int) -> CGContext? {
        CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    /// Cortiça: base caramelo com grânulos claros e escuros.
    static func texturaCortica() -> CGImage? {
        let w = 1360, h = 960
        guard let ctx = contexto(w, h) else { return nil }
        ctx.setFillColor(NSColor(red: 0.74, green: 0.57, blue: 0.37, alpha: 1).cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        var rng = GeradorDeterministico(semente: 13)
        for _ in 0..<9000 {
            let escuro = rng.proximo() > 0.45
            let cor = escuro ? NSColor(red: 0.48, green: 0.33, blue: 0.18, alpha: 1) : NSColor(red: 0.88, green: 0.74, blue: 0.54, alpha: 1)
            ctx.setFillColor(cor.withAlphaComponent(CGFloat(0.25 + rng.proximo() * 0.5)).cgColor)
            let r = CGFloat(0.8 + rng.proximo() * 3.2)
            ctx.fillEllipse(in: CGRect(x: CGFloat(rng.proximo()) * CGFloat(w), y: CGFloat(rng.proximo()) * CGFloat(h), width: r * 2, height: r * 1.6))
        }
        // marcas de tachinhas antigas
        for _ in 0..<60 {
            ctx.setFillColor(NSColor(red: 0.3, green: 0.2, blue: 0.1, alpha: 0.6).cgColor)
            ctx.fillEllipse(in: CGRect(x: CGFloat(rng.proximo()) * CGFloat(w), y: CGFloat(rng.proximo()) * CGFloat(h), width: 3, height: 3))
        }
        return ctx.makeImage()
    }

    /// Parede da sala: verde-acinzentado com listras verticais discretas e vinheta.
    static func texturaParede() -> CGImage? {
        let w = 1200, h = 780
        guard let ctx = contexto(w, h) else { return nil }
        ctx.setFillColor(NSColor(red: 0.2, green: 0.23, blue: 0.22, alpha: 1).cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        for x in stride(from: 0, to: w, by: 24) {
            ctx.setFillColor(NSColor(white: 1, alpha: x % 48 == 0 ? 0.035 : 0.015).cgColor)
            ctx.fill(CGRect(x: x, y: 0, width: 12, height: h))
        }
        return ctx.makeImage()
    }

    static func corVertice(_ v: Int) -> NSColor {
        NSColor(red: 0.93, green: 0.89, blue: 0.80, alpha: 1)
    }

    static let larguraPagina = 1440
    static let alturaPagina = 900

    /// Desenha a página (documento fictício) e corta em tiras verticais na ordem correta.
    @MainActor
    static func gerarDados(grafo g: Grafo, ordem: [Int]) -> DadosMontagem {
        let ordem = ordem.count == g.n ? ordem : Array(0..<g.n)
        let renderizador = ImageRenderer(content: PaginaDocumento()
            .frame(width: CGFloat(larguraPagina), height: CGFloat(alturaPagina)))
        renderizador.scale = 1
        guard let pagina = renderizador.cgImage else {
            return DadosMontagem(pagina: nil, tiras: Array(repeating: nil, count: g.n))
        }
        let w = Double(pagina.width) / Double(g.n)
        var tiras: [CGImage?] = Array(repeating: nil, count: g.n)
        for (p, v) in ordem.enumerated() {
            let x = (Double(p) * w).rounded()
            let x2 = (Double(p + 1) * w).rounded()
            tiras[v] = pagina.cropping(to: CGRect(x: x, y: 0, width: x2 - x, height: Double(pagina.height)))
        }
        return DadosMontagem(pagina: pagina, tiras: tiras)
    }

    /// Cada vértice é uma tira de papel com o seu pedaço da página.
    @MainActor
    static func objeto3D(_ v: Int, dados: DadosMontagem?) -> (entidade: Entity, tamanho: SIMD2<Float>) {
        let raiz = Entity()
        let altura: Float = 1.35
        var largura: Float = 0.25
        var material = UnlitMaterial(color: corVertice(v))
        if let tira = dados?.tiras[v] {
            largura = max(altura * Float(tira.width) / Float(tira.height), 0.2)
            if let tex = try? TextureResource(image: tira, options: .init(semantic: .color)) {
                material.color = .init(tint: .white, texture: .init(tex))
            }
        }
        material.faceCulling = .none
        let papel = ModelEntity(mesh: .generatePlane(width: largura, height: altura), materials: [material])
        raiz.addChild(papel)
        // leve inclinação, como uma tira presa às pressas no quadro (a remontagem endireita)
        raiz.orientation = simd_quatf(angle: (Float((v * 37) % 11) - 5) * 0.03, axis: [0, 0, 1])
        // sombra
        var sombra = UnlitMaterial(color: .black)
        sombra.blending = .transparent(opacity: .init(floatLiteral: 0.45))
        let s = ModelEntity(mesh: .generatePlane(width: largura, height: altura), materials: [sombra])
        s.position = [0.05, -0.05, -0.02]
        raiz.addChild(s)
        return (raiz, [largura, altura])
    }
}

/// Material da reconstrução: a página original e a tira de cada vértice.
final class DadosMontagem {
    let pagina: CGImage?
    /// tiras[v] = imagem da tira v
    let tiras: [CGImage?]

    init(pagina: CGImage?, tiras: [CGImage?]) {
        self.pagina = pagina
        self.tiras = tiras
    }
}

// MARK: - A página (fictícia) que foi triturada

struct PaginaDocumento: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(red: 0.96, green: 0.93, blue: 0.86)
            // pauta
            VStack(spacing: 0) {
                ForEach(0..<15, id: \.self) { _ in
                    Spacer()
                    Rectangle().fill(Color(red: 0.6, green: 0.7, blue: 0.85).opacity(0.35)).frame(height: 2)
                }
                Spacer()
            }
            Rectangle().fill(Color(red: 0.85, green: 0.35, blue: 0.35).opacity(0.5)).frame(width: 3).padding(.leading, 110)

            VStack(alignment: .leading, spacing: 16) {
                Text("LABORATÓRIO DE DOCUMENTOSCOPIA · CASO 1123/2026")
                    .font(.system(size: 30, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Color(red: 0.15, green: 0.2, blue: 0.4))
                Text("Relatório de reconstrução")
                    .font(.system(size: 64, weight: .bold, design: .serif))
                VStack(alignment: .leading, spacing: 6) {
                    Text("O documento retirado da fragmentadora")
                    Text("foi remontado tira por tira. A ordem")
                    Text("correta foi obtida pelo algoritmo de")
                    Text("Held-Karp e a página voltou a ser legível.")
                }
                .font(.system(size: 52, weight: .regular, design: .serif))
                HStack {
                    Text("Perito responsável: ________________")
                        .font(.system(size: 34, weight: .regular, design: .serif))
                    Spacer()
                }
            }
            .foregroundStyle(Color(red: 0.12, green: 0.12, blue: 0.16))
            .padding(.leading, 140)
            .padding(.top, 70)
            .padding(.trailing, 60)

            Text("CONFIDENCIAL")
                .font(.system(size: 70, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 0.8, green: 0.1, blue: 0.1).opacity(0.55))
                .padding(.horizontal, 20)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(red: 0.8, green: 0.1, blue: 0.1).opacity(0.55), lineWidth: 8))
                .rotationEffect(.degrees(-14))
                .offset(x: 900, y: 690)
        }
    }
}

// MARK: - Barra lateral: a lista de evidências

struct SecaoLateral: View {
    let dados: DadosMontagem?
    let n: Int

    var body: some View {
        if let d = dados {
            ForEach(0..<n, id: \.self) { v in
                HStack(spacing: 10) {
                    if let img = d.tiras[v] {
                        Image(decorative: img, scale: 1)
                            .resizable()
                            .frame(width: 14, height: 40)
                            .clipShape(.rect(cornerRadius: 2))
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Evidência \(v + 1)").font(Tema.fonte(12, peso: .semibold))
                        Text(v == 0 ? "tira com a margem esquerda" : "tira de papel")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(v + 1)")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(.black)
                        .frame(width: 20, height: 16)
                        .background(Color(nsColor: Tema.amareloEvidencia), in: .rect(cornerRadius: 3))
                }
            }
        } else {
            ProgressView().controlSize(.small)
        }
    }
}

// MARK: - Card de montagem (tiras lado a lado na ordem atual)

struct PainelMontagem: View {
    let sequencia: [Int]
    let ordem: [Int]
    let dados: DadosMontagem

    var body: some View {
        let n = dados.tiras.count
        let larguraTotal: CGFloat = 392
        let larguraTira = larguraTotal / CGFloat(max(n, 1))
        let altura = larguraTotal * CGFloat(Tema.alturaPagina) / CGFloat(Tema.larguraPagina)
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 0) {
                ForEach(0..<n, id: \.self) { p in
                    if p < sequencia.count, let img = dados.tiras[sequencia[p]] {
                        let certa = p < ordem.count && ordem[p] == sequencia[p]
                        Image(decorative: img, scale: 1)
                            .resizable()
                            .frame(width: larguraTira, height: altura)
                            .overlay(alignment: .bottom) {
                                Rectangle()
                                    .fill(certa ? Paleta.cor(Paleta.arvore) : Paleta.cor(Paleta.proibido))
                                    .frame(height: 3)
                            }
                    } else {
                        Rectangle()
                            .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                            .foregroundStyle(.secondary.opacity(0.5))
                            .frame(width: larguraTira, height: altura)
                    }
                }
            }
            .clipShape(.rect(cornerRadius: 6))
            HStack(spacing: 14) {
                Label("\(sequencia.count)/\(n) tiras colocadas", systemImage: "square.split.diagonal")
                Label("verde = posição certa · vermelho = errada", systemImage: "info.circle")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }
}
