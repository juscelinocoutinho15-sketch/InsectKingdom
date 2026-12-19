# Insect Kingdom

Explore o Laboratório de Insetos com o besouro. O projeto usa Godot 4 e GDScript, foi testado na versão 4.7.2 e inclui as imagens do HTML. Funciona sem navegador, internet ou plugins.

## Abrir e jogar

1. Extraia o ZIP inteiro para uma pasta em que você possa salvar alterações.
2. No gerenciador de projetos da Godot 4, clique em **Importar** e escolha o arquivo `project.godot` na pasta extraída.
3. Aguarde a importação das imagens. Pressione **F5** para rodar o projeto. Use **F8** para voltar ao editor.

| Comando | Efeito |
| --- | --- |
| WASD ou setas | Correr em oito direções. Segure duas teclas para correr na diagonal. |
| Q | Esquive-se na direção atual por 145 px, sem causar dano. A proteção dura do instante 0,04 s até 0,27 s e a recarga leva 0,8 s. |
| J | Cada toque alterna entre golpe frontal, varrida ampla e estocada com avanço de até 72 px. Cada golpe causa 20 de dano por alvo. Os últimos 150 ms aceitam um toque antecipado. |
| K | Investida de até 261 px, 35 de dano por alvo, recarga de 1,25 s. |
| L | Segure para recolher o besouro no casco. A proteção começa no quadro 9. |
| Espaço | Segure por até 1,2 s de carga e solte para golpear o solo. Dano de 20 a 80 em um raio de 100 a 225 px. |
| T | Alternar treino. Até três hologramas aparecem nas direções livres. O círculo vermelho avisa quando defender. Os pulsos simulam dano sem consumir vida. |
| Esc | Abrir a pausa e ajustar o volume ou voltar ao jogo. |
| F2 | Ver os obstáculos em rosa e a cápsula dos pés em verde. |
| R | Voltar à posição inicial olhando para sudeste. |
| F11 | Alternar tela cheia quando o jogo roda em janela própria. |
| Ritmo | Mudar a cadência da corrida de 0,65× a 1,50×, mantendo a velocidade. |

Em telas sensíveis ao toque, arraste o direcional no canto esquerdo. Para experimentá-lo com o mouse, selecione o nó **Painel** em `principal.tscn` e marque **Mostrar Direcional** no Inspetor.

O jogo inicia em tela cheia. Em **Esc → Tela e resolução**, escolha o modo de janela e uma resolução disponível no monitor. A preferência é salva em `user://video.cfg`.

## Primeira alteração

Abra `principal.tscn`. Na árvore da cena, selecione **Besouro**. No Inspetor, mude **Velocidade** de **367,5** para **280**, salve e aperte **F5**. Compare o tempo para ir do centro até o painel de missões à direita. Use a seta de restauração ao lado da propriedade para voltar ao valor original.

Para encontrar essa propriedade no código, abra `personagem/besouro.gd`. O atributo `@export_range` expõe a variável `velocidade` no Inspetor. Ao alterar a propriedade na cena, a Godot salva o valor daquela instância em `principal.tscn`.

O método `_physics_process(delta)` lê as ações do teclado e chama `avancar(entrada, delta)`. A expressão `entrada.normalized() * velocidade * delta` converte a velocidade em distância por atualização de física. A normalização mantém a mesma velocidade nas diagonais.

## Onde editar

| Arquivo | O que você pode mudar |
| --- | --- |
| `principal.tscn` | Posição inicial do besouro, câmera e cenas que compõem o jogo. |
| `principal.gd` | Ligações entre os sinais do painel e o restante do jogo. |
| `personagem/besouro.tscn` | Imagem animada e cápsula de colisão nos pés. |
| `personagem/besouro.gd` | Movimento, direção, sombra, corrida, ajuste de apoio e repouso. |
| `personagem/animacoes.tres` | Quadros de cada animação no recurso SpriteFrames. |
| `mundo/laboratorio.tscn` | Imagem de fundo, limites, obstáculos e marcadores das estações. |
| `mundo/ambiente.gd` | Luzes, bolhas, esporos, equipamentos e insetos do laboratório. |
| `mundo/mostrar_colisoes.gd` | Desenho de diagnóstico ativado com F2. |
| `interface/painel.tscn` e `interface/tema.tres` | Barras, botões, cores, fontes e menu de pausa. |
| `interface/painel.gd` e `interface/direcional.gd` | Atalhos, comandos da interface e direcional de toque. |

### Ajustar um obstáculo

Abra `mundo/laboratorio.tscn` na aba 2D. Expanda **Obstaculos** e selecione **Bancadas**. Arraste os vértices do polígono para mudar a área bloqueada. Salve, pressione **F5** e ative **F2**. O contorno rosa acompanha as alterações porque o jogo desenha o próprio polígono de colisão.

O mapa é uma imagem única. A câmera acompanha o jogador na horizontal pelo laboratório de 2823 × 1088. A estação de melhorias à esquerda e o painel à direita são referências visuais para futuras interações. O movimento usa move_and_collide em cada eixo para verificar o caminho inteiro da cápsula dos pés.

### Atalhos e impacto

Em **Esc → Atalhos das habilidades**, selecione uma ação e pressione uma tecla. Duas habilidades podem trocar de tecla. Movimento, treino, reinício, pausa, tela cheia e visualização de colisões têm teclas reservadas. Esc cancela a troca em andamento. Use **Restaurar teclas padrão** para desfazer as personalizações. O jogo salva a configuração em `user://atalhos.cfg`.

O golpe no chão cria rachaduras, poeira e fragmentos no ponto atingido. A intensidade depende da carga. As marcas desaparecem em até 2,3 segundos e não alteram a colisão. A recarga funciona sem indicadores circulares.

### Som

No menu de pausa (Esc), ajuste a música e os efeitos separadamente de 0 a 100%. Arraste as barras ou use os botões − e + em passos de 5%. Uma amostra toca após o ajuste dos efeitos. O jogo salva os dois volumes em `user://audio.cfg`. A música continua durante a pausa. Os efeitos de ambiente diminuem com a distância das fontes.

A trilha original **Luz de Âmbar** dura 80 segundos e se repete. A partitura e a síntese dos 19 efeitos estão em `ferramentas/som/compor.py`. Só é necessário Python com NumPy para editar e gerar novamente esses WAVs. A Godot reproduz os arquivos diretamente.

### Animação do laboratório

O nó `Mapa/Ambiente` usa as coordenadas da imagem original de 2172 × 724 px e herda a escala do mapa. Os efeitos ficam atrás do jogador e não possuem colisão. O método `observar` recebe a posição global dos pés para afastar os vaga-lumes e acender as luzes da porta. Oculte o nó para comparar com a arte estática.

A prévia em `ferramentas/animacao/laboratorio.webp` mostra oito segundos sem jogador. O jogo calcula os movimentos em tempo real. Para gerar uma nova sequência, execute `godot --script res://testes/previa_ambiente.gd` com renderização gráfica no Windows. Os quadros ficam em `%TEMP%/ik-ambiente`.

### Profundidade de objetos

A base física de cada objeto fica em Obstaculos. Para uma parte alta que pode ocultar o besouro, adicione um Polygon2D ao grupo recortes dentro de Laboratorio. Aplique mundo/profundidade.gd e associe a propriedade base ao CollisionPolygon2D correspondente. Use a textura do mapa e desenhe somente as partes opacas, deixando os vãos livres. Vários recortes podem compartilhar a mesma base.

A altura de referência acompanha o meio da base na coluna dos pés. Atrás do objeto, o recorte tem opacidade de 55% para manter o personagem visível. À frente, fica apenas a arte de fundo. Use uma base contínua por coluna e divida objetos com apoios independentes. Os contornos são lidos ao carregar a cena.

### Ajustar as animações

O recurso `personagem/animacoes.tres` referencia exclusivamente as 50 folhas de corpo inteiro em `arte/sprites`. São 920 quadros de 384 × 320 px com o chão em 294 px. Na corrida os pés sobem até 14 px durante cada fase aérea. Cada vista tem 32 quadros de repouso em 2 s e 24 do gesto de mexer no chifre em 1,4 s. Corrida (0,8 s), esquiva, os três golpes básicos, investida, casco e impacto têm 16 quadros por vista. O gesto começa após 6 s de repouso. O controlador espelha três das cinco vistas para cobrir as oito direções.

Abra `ferramentas/animacao/previa.html` para ver as nove ações, com pausa e avanço por quadro. A prévia repete cada sequência e permite inspecionar todas as poses. No jogo, segurar a defesa mantém o casco fechado e soltar percorre a sequência ao contrário. O tempo do impacto varia conforme a carga.

**Arte do besouro** — Use sempre sprites completos quadro a quadro. Preserve a proporção do desenho. Não use montagem articulada nem o gerador antigo. Os originais de corpo inteiro ficam em `ferramentas/animacao/originais` com sufixos 0 (frente), 1 (diagonal frontal), 2 (lateral), 3 (diagonal traseira) e 4 (costas).

Para reconstruir as folhas, execute `./ferramentas/animacao/gerar.ps1 todas` na raiz do projeto com o .NET Framework. O repouso de cada vista serve como referência de luminosidade para a corrida e o gesto lateral. O empacotador `Folhas.cs` isola as figuras da folha transparente, ordena os desenhos, ajusta o tamanho uniformemente e os alinha pela base. A publicação do SpriteFrames exige todas as folhas. Revise a ordem dos quadros se substituir um original.
## Teste automatizado

Com a Godot disponível no terminal como `godot`, rode na pasta do projeto.

```sh
godot --headless --import
godot --headless --script res://testes/laboratorio.gd
godot --headless --script res://testes/animacoes.gd
godot --headless --script res://testes/movimento.gd
godot --headless --script res://testes/combate.gd
```

O teste verifica as oito direções, os espelhamentos, a velocidade, a cadência, a parada, o reinício e a colisão ao sul. Ele usa os valores originais. Se mudar a velocidade ou a posição dos limites de propósito, atualize os resultados esperados em `testes/laboratorio.gd`.



### Mural de missões e cientista

Na parede norte, à direita das cápsulas âmbar, aproxime-se do mural com a exclamação. Para pesquisar melhorias, procure o cientista de jaleco ao lado do microscópio. Pressione a tecla indicada na tela ou toque no botão. O padrão é E. Se uma habilidade já usa E, o jogo preserva o atalho e escolhe uma tecla livre. É possível mudar a interação no menu de atalhos. Esc fecha a conversa.

O besouro começa com 3 pontos de pesquisa. As missões são repetíveis, uma por vez. Recolha as três amostras verdes para ganhar 2 pontos, derrote três hologramas do treino para ganhar 3 ou atravesse os três cristais dourados em investida para ganhar 4. A recompensa é automática. Volte ao mural para abandonar uma missão em andamento.

Cada nível custa 1, 2 e 3 pontos, respectivamente. Por nível, a quitina acrescenta 4 de dano aos três golpes básicos, as fibras reduzem em 0,15 s a recarga da investida e a ressonância acrescenta 10 de dano ao impacto. O progresso fica em `user://laboratorio.cfg` e permanece ao reiniciar o posicionamento do besouro.


### Veterinária e slimes

Abra o Terrário com a veterinária para escolher até dois slimes. Eles seguem o caminho do besouro. Durante combate com acertos contínuos, um slime de cada vez executa uma animação própria, sem dano ou bônus. A primeira ocorre após 2,5 segundos de combate e as seguintes a cada 5 a 8 segundos. Cada salto dura meio segundo e deixa uma poça por 1,25 segundo. A bancada de acessórios permanece no cenário com as compras desativadas.

Cada missão concede um ovo de cor aleatória. Na aba Incubadoras, escolha uma das quatro cápsulas livres e depois o ovo. A eclosão leva um minuto de tempo real, inclusive fora do jogo. O slime herda a cor do ovo e recebe um humor permanente entre Feliz, Indiferente, Caipira, Esnobe, Medroso e Comilão. O humor é visual. Use Acolher para adicionar o recém-nascido à coleção.

O arquivo de progresso preserva a seção antiga de pets. A migração converte os antigos companheiros e ovos nas cores verde, vermelha e roxa e mantém a equipe. Os novos dados ficam na seção slimes.
