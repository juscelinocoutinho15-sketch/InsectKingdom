# Fase 2 — Tela e interface

## Mudanças

- A resolução de referência passou a 1920×1080. O jogo inicia em tela cheia sem borda por padrão.
- F11 alterna entre tela cheia e janela. Em **Esc → Tela e resolução**, é possível escolher o modo e uma resolução de janela compatível com o monitor. A preferência fica em `user://video.cfg`.
- A interface usa expansão do espaço disponível. As barras, o minimapa, a vida do chefe e os indicadores de jogadores acompanham as bordas ou o centro da tela.
- As janelas ilustradas do laboratório e do mercador ajustam sua escala e permanecem centralizadas. Os controles de toque acompanham os cantos.
- A câmera calcula o zoom e os limites a partir do espaço visível. No laboratório, o enquadramento respeita a faixa ocupada pela arte entre as barras. Em proporções estreitas, o zoom aumenta para preencher a tela.
- O HUD da expedição, a vitrine do mercador e o menu de vídeo possuem cenas editáveis em `interface`. As listas e os cartões de conteúdo continuam sendo montados conforme os dados do jogo.

Os fundos existentes foram preservados. A reconstrução de arte em resolução nativa permanece para a etapa visual prevista no planejamento.

## Verificação

O teste `testes/tela.gd` verifica câmera, HUD e janelas nas proporções abaixo usando o viewport do Godot 4.8.

| Resolução | Proporção |
| --- | --- |
| 1280×720 | 16:9 |
| 1920×1080 | 16:9 |
| 2560×1440 | 16:9 |
| 3440×1440 | Ultrawide |
| 1920×1200 | 16:10 |
| 1024×768 | 4:3 |

O teste também abre as bancadas, verifica os comandos de toque e confere a gravação das opções de vídeo. Os testes de laboratório, expedição, Goliat, mercador, clínica, som, combate, vida, resgate, terrário e atalhos passaram em cópia isolada.

Uma execução gráfica no Windows confirmou a alternância entre tela cheia e janela. Foram inspecionadas capturas em 1280×720 e 1024×768. As demais resoluções foram verificadas por redimensionamento do viewport. O toque foi verificado por simulação, sem dispositivo físico.

## Capturas

- [Expedição](fase_2_expedicao.png)
- [Escolha de expedição](fase_2_missoes.png)
- [Clínica](fase_2_clinica.png)
- [Pesquisa em 4:3](fase_2_pesquisa_4x3.png)
- [Mercador em 4:3](fase_2_mercador_4x3.png)

## Como repetir

Abra o projeto no Godot 4.8. Use F11 para alternar o modo de exibição e abra o menu de pausa para ajustar a janela.

```powershell
godot --headless --script res://testes/tela.gd
godot --headless --script res://testes/expedicao.gd
```

O Godot registrou um aviso de leitura de certificados no ambiente de teste. A validação de dois computadores e a leitura em monitor ultrawide físico continuam pendentes.
