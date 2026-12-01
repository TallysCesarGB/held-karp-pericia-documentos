import Testing
@testable import MontagemCore

// Valores de referência conferidos com uma implementação independente em Python.

let vocTeste = Vocabulario(peca: "peça", pecas: "peças", feminino: true, produto: "o todo",
                           significadoCusto: "custo", significadoIncompativel: "incompatível",
                           motivoInicio: "Começa na 1.", objetivo: "montar")

@Test func grafosDaImagem() {
    #expect(Dados.pequeno.n == 5 && Dados.pequeno.arestas.count == 8)
    #expect(Dados.grande.n == 18 && Dados.grande.arestas.count == 45)
}

@Test func forcaBrutaCaminhoPequeno() {
    let r = forcaBruta(Dados.pequeno)
    #expect(r.testadas.count == 24)
    #expect(r.melhorCusto == 11)
    #expect(r.melhorRota == [0, 1, 3, 4, 2])
}

@Test func heldKarpCaminho() {
    #expect(heldKarp(custo: Dados.pequeno.adjacencia).custo == 11)
    let g = heldKarp(custo: Dados.grande.adjacencia)
    #expect(g.custo == 369)
    #expect(g.rota == [0, 1, 2, 3, 8, 9, 4, 5, 6, 10, 14, 17, 16, 13, 15, 12, 7, 11])
    #expect(Set(g.rota).count == 18)                       // nenhuma peça repetida
    #expect(Dados.grande.custoNoGrafo(g.rota) == 369)      // só ligações compatíveis
}

@Test func retrocesso() {
    #expect(gulosoComRetrocesso(custo: Dados.pequeno.adjacencia).custo == 11)
    let r = gulosoComRetrocesso(custo: Dados.grande.adjacencia)
    #expect(r.custo == 406)                                  // válida, mas 10% acima do ótimo
    #expect(r.rota == [0, 1, 2, 3, 8, 9, 4, 5, 6, 10, 14, 13, 12, 7, 11, 15, 16, 17])
    #expect(Dados.grande.custoNoGrafo(r.rota) == 406)
    #expect(r.retrocessos > 0)
}

@Test func laboratorio() {
    let exs = AlgoritmoID.allCases.map { executar($0, em: Dados.grande, vocabulario: vocTeste, limiteSegundos: 0.3) }
    let r = ranking(exs)
    #expect(r.first?.algoritmo == .heldKarp)
    #expect(exs.first { $0.algoritmo == .retrocesso }?.custo == 406)
    for e in exs { #expect(e.quadros().count == e.analisadas.count + 1) }
}
