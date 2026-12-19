# Fase 0 — Diagnóstico do Insect Kingdom

## Decisões do projeto

- Plataforma inicial Windows.
- Resolução de referência 1920×1080.
- Cada personagem terá habilidades próprias.
- Os saves antigos poderão ser migrados, preservando o progresso.
- A direção artística do laboratório, dos inimigos e dos cenários permanece como está nesta etapa.

## Situação inicial

O projeto usa Godot 4.8 com GL Compatibility. A janela padrão está em 1045×680 sobre um canvas de 1672×1088. Há alternância de tela cheia, mas vários elementos da interface usam coordenadas fixas. O laboratório tem limites fixos e as salas da expedição medem 3072×2048.

Os fundos principais têm 1536×1024 e são ampliados para o tamanho da sala. Os shaders de água alteram a amostragem em regiões específicas. A iluminação das margens varia sem deslocar os vértices. As folhas do personagem já possuem mipmaps nos imports atuais. As 55 folhas ocupam 487,5 MiB em RGBA sem compressão, antes dos mipmaps. Isso é uma estimativa dos pixels de origem, sem equivaler à memória efetivamente residente.

Os inimigos comuns já escolhem o jogador vivo mais próximo e reavaliam o alvo a cada 1,1 s, com margem de troca de 28%. O Goliat tem sua própria seleção por vida. Os três golpes básicos ainda usam 20 de dano e duração de 0,5 s. O save novo começa sem pets.

As músicas permanecem em WAV. A pasta `audio` ocupa aproximadamente 41,6 MiB. O exportador já exclui algumas artes antigas. A pasta `novo-projeto-de-jogo` contém outro projeto Godot e precisa ser avaliada antes de qualquer remoção.

## Testes executados

Os testes foram executados em uma cópia temporária com Godot 4.8, preservando o save e os arquivos de execução do projeto de trabalho.

| Teste | Resultado |
| --- | --- |
| Abertura da cena principal | Concluída |
| Movimento | 36.736 passos, nenhum salto registrado |
| Animações | 920 quadros distintos, margem mínima de 18 px |
| Combate e HUD | Aprovados após corrigir a preparação dos pets no teste do HUD |
| Feira e mercador | Aprovados após atualizar expectativas de coleta e distância de atração |
| Clínica, laboratório e terrário | Aprovados |
| Expedição, Goliat, minhoca e resgate | Aprovados |
| Atalhos | Aprovados |
| Cooperativo local | Dois processos concluíram o percurso |

O teste cooperativo local não substitui o teste com dois computadores. A renderização foi verificada com OpenGL em uma Radeon RX 5700 XT. Foram capturadas referências do HUD e do Goliat nesta pasta.

## Medição gráfica inicial

A medição usou a janela padrão, OpenGL, janela oculta e amostras de aproximadamente 6 s após 2 s de aquecimento. Os valores servem como referência deste ambiente de execução.

| Cena | FPS médio | Tempo médio | P95 | Memória de vídeo | Texturas |
| --- | ---: | ---: | ---: | ---: | ---: |
| Laboratório | 24,1 | 41,45 ms | 43,55 ms | 833,2 MiB | 818,2 MiB |
| Expedição | 24,1 | 41,54 ms | 45,19 ms | 842,5 MiB | 826,4 MiB |
| Goliat | 24,2 | 41,33 ms | 44,59 ms | 842,7 MiB | 826,5 MiB |

O Godot registrou erros de inicialização do renderizador GLES3 e um aviso do ambiente sobre certificados. Os testes gráficos concluíram. A janela oculta e esses erros limitam a comparação com uma sessão normal. Vale repetir a medição com janela visível e em tela cheia antes de definir metas de desempenho.

O teste reproduzível está em `testes/medicao_fase_0.gd`. Abra um terminal na pasta do projeto e execute o Godot 4.8 com `--script res://testes/medicao_fase_0.gd`. Use o executável do Godot instalado na máquina.

## Próximas etapas

1. Revisar recursos sem referência e filtros de exportação. Preservar os saves e mover artes antigas apenas depois de verificar referências dinâmicas.
2. Adaptar a interface e a câmera para 1920×1080 e outras proporções de tela no Windows.
3. Refinar a experiência cooperativa e repetir o percurso com dois computadores.
4. Melhorar o combate com habilidades próprias por classe.
5. Comparar o desempenho gráfico em janela visível e ajustar custos medidos.
6. Introduzir a seleção de personagens gradualmente, preservando a arte atual do mundo.

## Lista de verificação manual

- Laboratório — caminhar atrás de objetos, interagir com bancadas e abrir a porta.
- Expedição — percorrer bifurcações, entrar e sair da sala especial e recolher seiva.
- Chefe — observar chegada, mudança de fase e retorno após as hordas.
- Cooperativo — conferir a visão dos pets, a ordem visual dos jogadores e a passagem conjunta pelas portas.
- Interface — verificar HUD com zero, um e dois pets, itens rápidos e tela cheia.
