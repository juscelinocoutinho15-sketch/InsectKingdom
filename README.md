# Insect Kingdom

Explore o Laboratório de Insetos com o besouro. O projeto usa Godot 4 e GDScript, foi testado na versão 4.7.2 e inclui as imagens do HTML. Funciona sem navegador, internet ou plugins.

## Abrir e jogar

1. Extraia o ZIP inteiro para uma pasta em que você possa salvar alterações.
2. No gerenciador de projetos da Godot 4, clique em **Importar** e escolha o arquivo `project.godot` na pasta extraída.
3. Aguarde a importação das imagens. Pressione **F5** para rodar o projeto. Use **F8** para voltar ao editor.

| Comando | Efeito |
| --- | --- |
| WASD ou setas | Mover em oito direções. Segure duas teclas para andar na diagonal. |
| Esc | Pausar ou continuar. |
| F2 | Ver os obstáculos em rosa e a cápsula dos pés em verde. |
| R | Voltar à posição inicial olhando para sudeste. |
| F11 | Alternar tela cheia quando o jogo roda em janela própria. |
| Ritmo | Mudar a cadência da caminhada de 0,65× a 1,50×, mantendo a velocidade. |

Em telas sensíveis ao toque, arraste o direcional no canto esquerdo. Para experimentá-lo com o mouse, selecione o nó **Painel** em `principal.tscn` e marque **Mostrar Direcional** no Inspetor.

## Primeira alteração

Abra `principal.tscn`. Na árvore da cena, selecione **Besouro**. No Inspetor, mude **Velocidade** de **210** para **280**, salve e aperte **F5**. Compare o tempo para ir do centro até o painel de missões à direita. Use a seta de restauração ao lado da propriedade para voltar ao valor original.

Para encontrar essa propriedade no código, abra `personagem/besouro.gd`. O atributo `@export_range` expõe a variável `velocidade` no Inspetor. Ao alterar a propriedade na cena, a Godot salva o valor daquela instância em `principal.tscn`.

O método `_physics_process(delta)` lê as ações do teclado e chama `avancar(entrada, delta)`. A expressão `entrada.normalized() * velocidade * delta` converte a velocidade em distância por atualização de física. A normalização mantém a mesma velocidade nas diagonais.

### Exercício opcional de programação

Para fazer o besouro andar mais rápido enquanto você segura **Shift**, abra **Projeto → Configurações do Projeto → Mapa de Entrada**. Crie a ação `correr` e associe a tecla **Shift**. Em `avancar()`, substitua a linha que começa com `passo = entrada.normalized()` por estas duas, mantendo o recuo do bloco.

```gdscript
var fator := 1.5 if Input.is_action_pressed("correr") else 1.0
passo = entrada.normalized() * velocidade * fator * delta + _fracao
```

Salve e segure **Shift + D**. Esse exemplo aumenta a distância percorrida enquanto a tecla está pressionada. A barra **Ritmo** continua controlando a animação separadamente.

## Onde editar

| Arquivo | O que você pode mudar |
| --- | --- |
| `principal.tscn` | Posição inicial do besouro, câmera e cenas que compõem o jogo. |
| `principal.gd` | Ligações entre os sinais do painel e o restante do jogo. |
| `personagem/besouro.tscn` | Imagem animada e cápsula de colisão nos pés. |
| `personagem/besouro.gd` | Movimento, direção, sombra, caminhada, ajuste de apoio e repouso. |
| `personagem/animacoes.tres` | Quadros de cada animação no recurso SpriteFrames. |
| `mundo/laboratorio.tscn` | Imagem de fundo, limites, obstáculos e marcadores das estações. |
| `mundo/mostrar_colisoes.gd` | Desenho de diagnóstico ativado com F2. |
| `interface/painel.tscn` e `interface/tema.tres` | Barras, botões, cores, fontes e menu de pausa. |
| `interface/painel.gd` e `interface/direcional.gd` | Atalhos, comandos da interface e direcional de toque. |

### Ajustar um obstáculo

Abra `mundo/laboratorio.tscn` na aba 2D. Expanda **Obstaculos** e selecione **Bancadas**. Arraste os vértices do polígono para mudar a área bloqueada. Salve, pressione **F5** e ative **F2**. O contorno rosa acompanha as alterações porque o jogo desenha o próprio polígono de colisão.

O mapa é uma imagem única. A câmera acompanha o jogador na horizontal pelo laboratório de 2823 × 1088. A estação de melhorias à esquerda e o painel à direita são referências visuais para futuras interações. O personagem pode cobrir parte de um objeto com a cabeça antes que os pés encostem nele.

### Ajustar as animações

Abra `personagem/besouro.tscn`, selecione **Animacao** e abra o recurso **Sprite Frames**. Há quatro vistas para cada estado. Assim como no HTML, as três direções para cima compartilham a arte de costas. O script espelha as vistas necessárias.

As poses principais ficam em arte/besouro_novo.png e as intermediárias em arte/transicoes.png. Cada linha representa uma vista (frente, diagonal, lateral e costas). As colunas mostram postura neutra, duas passadas, descanso e toque no chifre. A caminhada percorre oito quadros em 1 s no ritmo padrão. O repouso dura 2 s por ciclo. Após 6 s parado, o gesto dura 1,4 s. Os PNGs anteriores permanecem como arquivo histórico.
## Teste automatizado

Com a Godot disponível no terminal como `godot`, rode na pasta do projeto.

```sh
godot --headless --import
godot --headless --script res://testes/laboratorio.gd
```

O teste verifica as oito direções, os espelhamentos, a velocidade, a cadência, a parada, o reinício e a colisão ao sul. Ele usa os valores originais. Se mudar a velocidade ou a posição dos limites de propósito, atualize os resultados esperados em `testes/laboratorio.gd`.


