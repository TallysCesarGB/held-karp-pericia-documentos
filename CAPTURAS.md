# Guia de captura das imagens do app

O README já aponta para estes arquivos em `docs/images/`. Hoje eles são placeholders "CAPTURA PENDENTE".
Grave no seu Mac e **substitua com o mesmo nome**.

| Arquivo | O que mostrar | Dica |
|---|---|---|
| `app-demo.gif` | Grafo de 18 tiras, botão **Executar todos**: barbante sendo amarrado até a página montar | 15–25 s, 960 px de largura |
| `app-sala.png` | A sala 3D com o quadro de cortiça em destaque | Gire a câmera um pouco para mostrar a profundidade |
| `app-laboratorio.gif` | Laboratório executando todos os algoritmos até o ranking final | Gerado a partir de uma gravação de tela |
| `app-ranking.png` | Ranking final (já incluído, pode trocar por uma versão melhor) | — |

## Capturar imagens

`⌘ ⇧ 4`, depois **Espaço**, e clique na janela do app. Segure **⌥** ao clicar para tirar a sombra.

## Gravar o GIF

1. `⌘ ⇧ 5` → **Gravar parte selecionada** → selecione a janela → **Gravar**. Pare na barra de menus.
2. Converta o `.mov` com o ffmpeg (`brew install ffmpeg`):

```bash
ffmpeg -i gravacao.mov -vf "fps=15,scale=960:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer" -loop 0 docs/images/app-demo.gif
```

Se o GIF passar de ~10 MB, reduza para `fps=12` ou `scale=800:-1`. Alternativa sem terminal: o app gratuito **Kap**.

## Publicar no GitHub

```bash
cd held-karp-pericia-documentos
gh repo create held-karp-pericia-documentos --public --source=. --push \
  --description "Reconstrução de documentos triturados com Held-Karp · Swift, SwiftUI, RealityKit e Liquid Glass"
```

Sem o `gh`: crie o repositório vazio em github.com/new e rode
`git remote add origin https://github.com/TallysCesarGB/held-karp-pericia-documentos.git && git push -u origin main`.

Depois, na página do repositório, adicione os *topics*: `swift`, `swiftui`, `realitykit`, `liquid-glass`,
`held-karp`, `tsp`, `dynamic-programming`, `algorithms`, `macos`.
