<div align="center">

# 🔎 Perícia de Documentos · Held-Karp

**Reconstruindo um documento triturado com o Problema do Caixeiro Viajante**

Simulação 3D para macOS em **Swift 6 · SwiftUI · RealityKit · Liquid Glass** que compara força bruta,
o algoritmo guloso com retrocesso e o **Held-Karp** (programação dinâmica) na montagem de tiras de papel.

![Swift](https://img.shields.io/badge/Swift-6.2-F05138?logo=swift&logoColor=white)
![macOS](https://img.shields.io/badge/macOS-26%20Tahoe-000000?logo=apple&logoColor=white)
![RealityKit](https://img.shields.io/badge/RealityKit-3D-4A90E2)
![Licença](https://img.shields.io/badge/licença-MIT-green)

<img src="docs/images/app-demo.gif" alt="Simulação completa: o barbante liga as tiras no quadro de cortiça" width="820">

</div>

---

## Sumário

- [O caso](#-o-caso)
- [Do papel ao grafo](#-do-papel-ao-grafo)
- [Os três algoritmos](#-os-três-algoritmos)
- [A fórmula do Held-Karp](#-a-fórmula-do-held-karp)
- [Por que o guloso erra](#-por-que-o-guloso-erra)
- [Resultados](#-resultados)
- [A simulação](#-a-simulação)
- [Arquitetura](#-arquitetura)
- [Técnicas usadas](#-técnicas-usadas)
- [Como executar](#-como-executar)
- [Validação](#-validação)
- [Referências](#-referências)

---

## 🗂 O caso

Um documento passou por uma fragmentadora de tiras. Sobraram **18 tiras verticais**, fora de ordem.
O perito precisa descobrir **em que ordem colá-las** para a página voltar a ser legível.

<div align="center">
<img src="docs/images/pagina-remontada.gif" alt="Página sendo remontada: ordem recolhida, ordem do guloso e ordem do Held-Karp" width="680">
<br><sub>Ordem recolhida → guloso (11/18 tiras no lugar) → Held-Karp (18/18). Barra verde: tira na posição correta.</sub>
</div>

## 🧩 Do papel ao grafo

| Mundo real | Modelo |
|---|---|
| Tira de papel | Vértice |
| Encaixe entre duas tiras | Aresta |
| Quanto a borda de uma tira *não* combina com a outra | Peso da aresta (menor = encaixe melhor) |
| Tiras que não podem ficar lado a lado | Sem aresta (custo ∞) |
| Ordem de colagem | **Caminho Hamiltoniano** começando na tira 1 |

O problema vira uma variante do **Caixeiro Viajante (TSP)**: visitar todos os vértices **uma única vez**
com o menor custo total. Como é uma montagem, o caminho é **aberto** (não volta ao início).

Os grafos usados são os do trabalho (5 e 18 vértices, pesos fixos):

<div align="center"><img src="docs/images/grafos-referencia.png" alt="Grafos de referência com 5 e 18 vértices" width="720"></div>

> **Por que não usar Dijkstra?** Em uma rota de telescópio ou de entregas, passar de novo por um ponto é permitido,
> então dá para fechar o grafo com Dijkstra (todos os caminhos mínimos). Aqui **cada tira só pode ser usada uma vez**:
> um "atalho" que reusa uma tira não existe no papel. Por isso a matriz de compatibilidade é usada diretamente,
> com **∞** onde não há encaixe.

## ⚙️ Os três algoritmos

| Algoritmo | Ideia | Complexidade | Garante o ótimo? |
|---|---|---|---|
| **Força bruta** | Testa todas as ordens possíveis | O(n!) → 17! ≈ 355 trilhões | Sim, se terminar |
| **Guloso com retrocesso** (Lehmer, anos 1950; Walker, 1960) | Cola sempre a tira mais barata; se travar, volta um passo | Rápido na prática | Não |
| **Held-Karp** (1962) | Programação dinâmica sobre subconjuntos de tiras | O(n²·2ⁿ) | **Sim** |

<div align="center"><img src="docs/images/crescimento.png" alt="Crescimento de (n-1)! contra n²·2ⁿ" width="760"></div>

## 📐 A fórmula do Held-Karp

$$
C(S, j) = \min_{k \in S,\ k \neq j} \big[\, C(S \setminus \{j\},\ k) + d(k, j) \,\big]
$$

| Símbolo | Significado na perícia |
|---|---|
| **S** | Conjunto de tiras já coladas (sempre inclui a tira 1) |
| **j** | Tira que fica **por último**, na ponta direita da colagem |
| **k** | Tira que estava na ponta **antes** de colar *j* |
| **d(k, j)** | Custo de colar *j* ao lado de *k* |
| **C(S, j)** | Menor custo para colar exatamente as tiras de *S* terminando em *j* |

A sacada: **não importa a ordem interna** de S, só *quais* tiras já foram usadas e *qual* está na ponta.
Isso reduz 17! ordens para 17 · 2¹⁶ ≈ **1,1 milhão de estados**.

**Exemplo real, no momento em que a tira 15 está na ponta (custo acumulado 231):**

```
C(S ∪ {18}, 18) = C(S, 15) + d(15, 18) = 231 + 21 = 252
C(S ∪ {14}, 14) = C(S, 15) + d(15, 14) = 231 + 20 = 251   ← guloso escolheria só este
```

O Held-Karp **guarda os dois estados**. No fim, compara todas as pontas possíveis:

```
C(T, 12) = C(T − {12}, 8) + d(8, 12) = 344 + 25 = 369   ← ótimo
C(T,  8) = 374
C(T,  3) = 377
```

## 🧠 Por que o guloso erra

Na tira 15 o guloso vê duas opções: colar a **14 (custo 20)** ou a **18 (custo 21)**. Ele economiza 1 ponto
e escolhe a 14. Essa decisão deixa as tiras **16, 17 e 18 isoladas** no fim, e ele é obrigado a fazer o encaixe
**12 → 16, que custa 43**.

<div align="center">
<img src="docs/images/guloso-vs-heldkarp.gif" alt="Guloso e Held-Karp lado a lado a partir da tira 15" width="820">
<br><sub>Economizar 1 ponto agora custou 37 pontos no final: 406 × 369.</sub>
</div>

## 📊 Resultados

| Grafo | Força bruta | Guloso com retrocesso | Held-Karp |
|---|---|---|---|
| **5 tiras** | ótimo em 24 ordens | 11 | **11** (ótimo) |
| **18 tiras** | ≈ 102 milhões de ordens em 5 s → **≈ 202 dias** estimados | 406 (+10%) | **369** (ótimo) |

<div align="center"><img src="docs/images/comparacao.png" alt="Custo e trabalho de cada algoritmo" width="820"></div>

> **Nota sobre a imagem original:** o rótulo "56" no grafo de 18 vértices pode pertencer à aresta 4–14 ou 9–14.
> As duas foram definidas como 56. O resultado ótimo **não muda** para qualquer peso de 9–14 ≥ 15.

## 🎬 A simulação

| Sala de investigação 3D | Laboratório com ranking |
|---|---|
| <img src="docs/images/app-sala.png" alt="Sala de investigação com quadro de cortiça" width="420"> | <img src="docs/images/app-ranking.png" alt="Ranking dos algoritmos" width="420"> |

- **Sala de investigação em 3D:** paredes, janela com persiana, mesa, armário, fragmentadora, luminária pendente
  e o quadro de cortiça com as tiras presas por alfinetes.
- **Barbante vermelho:** à medida que o algoritmo decide, um fio torcido é amarrado de tira em tira. O grafo
  lateral pisca as rotas que estão sendo analisadas.
- **Montagem no quadro:** quando a rota termina, as tiras são realinhadas e a página aparece.
- **Laboratório:** roda cada algoritmo separadamente ou todos em sequência e mostra métricas e ranking final.
  A força bruta em 18 tiras exibe um aviso de "perícia inconclusiva" e passa para o próximo.
- **Roteiro didático:** capítulos (força bruta → retrocesso → compatibilidade → Held-Karp → resultados)
  que narram cada etapa.

<div align="center"><img src="docs/images/app-laboratorio.png" alt="Laboratório executando os algoritmos e exibindo o ranking final" width="760"></div>

## 🏗 Arquitetura

```
PericiaDocumentos/
├── Package.swift
├── Sources/
│   ├── MontagemCore/          # Lógica pura, sem UI (testável)
│   │   ├── Grafo.swift        # Grafo ponderado, matriz de compatibilidade (∞ = sem encaixe)
│   │   ├── Dados.swift        # Grafos de 5 e 18 tiras
│   │   ├── Algoritmos.swift   # Força bruta, guloso com retrocesso, Held-Karp
│   │   ├── Laboratorio.swift  # Execução, métricas e ranking
│   │   ├── Quadro.swift       # Quadros da animação passo a passo
│   │   └── Roteiro.swift      # Capítulos e vocabulário do tema
│   └── PericiaDocumentos/     # App macOS
│       ├── App.swift
│       ├── ModeloSimulacao.swift  # Estado (@Observable) e sequência de animações
│       ├── CenaMontagem.swift     # RealityView, câmera, barbante, montagem
│       ├── Tema.swift             # Sala 3D, texturas procedurais, materiais
│       ├── Grafo2DView.swift      # Grafo lateral em SwiftUI Canvas
│       ├── ContentView.swift      # Layout com Liquid Glass
│       ├── LaboratorioView.swift  # Ranking detalhado
│       ├── Montagem.swift
│       └── Paleta.swift
└── Tests/MontagemCoreTests/
```

**Separação de responsabilidades:** os algoritmos não sabem que existe uma interface. Eles devolvem uma sequência
de quadros (`Quadro`) que a camada visual apenas reproduz. Isso permite testar os resultados sem abrir o app
e reaproveitar o mesmo núcleo em outros temas. O projeto nasceu com três temas (telescópio, DNA e perícia)
compartilhando o mesmo núcleo.

## 🛠 Técnicas usadas

**Algoritmos e modelagem**
- Redução de um problema físico (tiras de papel) a um caminho Hamiltoniano de custo mínimo
- Programação dinâmica com **bitmask** sobre subconjuntos (`1 << n` estados) e reconstrução do caminho por predecessores
- Busca gulosa com retrocesso (backtracking) e estimativa estatística do tempo da força bruta por amostragem

**Swift e macOS**
- **Swift 6.2** com Swift Package Manager e alvo separado para a lógica (`MontagemCore`)
- **SwiftUI** com `@Observable` e `Canvas` para o grafo 2D
- **Liquid Glass** (macOS 26): `glassEffect`, `GlassEffectContainer`, `.buttonStyle(.glass)` e `.glassProminent`

**RealityKit e 3D**
- `RealityView` com câmera virtual em perspectiva, órbita e zoom pelo mouse e trackpad
- **Malhas procedurais** com `MeshDescriptor`: fio de barbante torcido ao longo de uma curva, tubos e anéis
- **Texturas geradas em código** (`TextureResource(image:options:)`): cortiça, papel, piso, etiquetas de peso
- Padrão **ECS** (`Component` + `System`) para animações contínuas
- Iluminação da cena com luminária pendente e materiais físicos (`PhysicallyBasedMaterial`)

**Qualidade**
- Testes unitários com resultados conhecidos (5 tiras = 11; 18 tiras = 369)
- **Validação cruzada** com uma implementação independente em Python

## ▶️ Como executar

**Requisitos:** macOS 26 (Tahoe) ou superior · Xcode 26 / Swift 6.2

```bash
git clone https://github.com/TallysCesarGB/held-karp-pericia-documentos.git
cd held-karp-pericia-documentos

swift run -c release        # abre a simulação
swift test                  # roda os testes do núcleo
```

Ou abra a pasta no Xcode (`File › Open…`) e rode o esquema **PericiaDocumentos**.

**Controles da câmera:** arrastar gira · rolagem ou pinça aproxima e afasta.

## ✅ Validação

Os resultados do Swift foram conferidos com uma implementação independente em Python
do Held-Karp. As duas chegaram aos mesmos custos ótimos (**11** e **369**) e à mesma ordem:

```
1 → 2 → 3 → 4 → 9 → 10 → 5 → 6 → 7 → 11 → 15 → 18 → 17 → 14 → 16 → 13 → 8 → 12
```

## 📚 Referências

- HELD, M.; KARP, R. M. *A Dynamic Programming Approach to Sequencing Problems*. Journal of the SIAM, v. 10, n. 1, 1962.
- BELLMAN, R. *Dynamic Programming Treatment of the Travelling Salesman Problem*. Journal of the ACM, v. 9, n. 1, 1962.
- WALKER, R. J. *An Enumerative Technique for a Class of Combinatorial Problems*. Proc. Symposia in Applied Mathematics, 1960.
- CORMEN, T. H. et al. *Algoritmos: Teoria e Prática*. 3. ed. Elsevier, 2012.
- APPLE. *RealityKit* e *Applying Liquid Glass to custom views*. Apple Developer Documentation.

---

<div align="center">

Feito por **Tallys Cesar Gurgel Batista** · Análise e Desenvolvimento de Sistemas · IFRN Campus Pau dos Ferros

[GitHub](https://github.com/TallysCesarGB) · Licença [MIT](LICENSE)

</div>
