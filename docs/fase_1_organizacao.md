# Fase 1 — Organização e exportação

## O que mudou

- As pastas antigas `arte/animado`, `arte/caminhada`, `arte/repouso` e `arte/poses` foram preservadas em `_arquivo/arte`.
- As imagens antigas `besouro_novo.png`, `laboratorio.jpg`, `refugio.png`, `estufa.png`, `terrario.png`, `terrario_contaminado.png`, `consumiveis.png` e `petshop.png` também foram arquivadas, junto com seus arquivos de importação.
- O projeto Godot vazio e independente `novo-projeto-de-jogo` foi movido para `_arquivo/novo-projeto-de-jogo`.
- As quatro músicas passaram a usar OGG Vorbis, com repetição habilitada. Os WAV originais e seus arquivos de importação permanecem em `_arquivo/audio`.
- A exportação Windows exclui `testes`, `ferramentas` e `_arquivo`. A pasta `_arquivo` contém `.gdignore`.
- A função `recompensa()` de `mundo/pets.gd` foi removida após a busca não encontrar chamadas no projeto. Os dois métodos identificados como callbacks do Godot foram mantidos.

Antes de arquivar, foram pesquisados caminhos literais, nomes usados em caminhos dinâmicos e UIDs de importação em scripts, cenas, recursos e configurações. Também foi verificada a ausência de referências ao projeto independente. O explorador de recursos órfãos do editor não foi usado nesta etapa.

## Tamanho medido

Foram gerados pacotes PCK em uma cópia isolada com Godot 4.8, antes e depois da mudança.

| Pacote | Bytes | MiB |
| --- | ---: | ---: |
| Antes | 182.428.836 | 173,98 |
| Depois | 166.449.624 | 158,74 |

A redução foi de 15,24 MiB, cerca de 8,76%. A medição corresponde ao PCK, sem o executável Windows. O arquivo de preservação continua ocupando espaço na pasta de trabalho.

## Validação

- A importação das quatro faixas foi concluída. As durações foram preservadas e uma reprodução atravessou o fim da faixa com repetição ativa.
- Os testes de som, clínica, laboratório, bancadas, vida, combate, resgate, terrário, atalhos e expedição passaram na cópia isolada.
- Os percursos de Goliat e mercador também passaram. O PCK final foi exportado e não incluiu os diretórios excluídos.
- O Godot registrou um aviso sobre a leitura do armazenamento de certificados neste ambiente. Os testes concluíram apesar do aviso.
- As faixas foram convertidas com qualidade Vorbis 9, mantendo os canais e a frequência de origem. A comparação auditiva em uma sessão normal de jogo ainda precisa ser feita.

## Como testar no Windows

Abra o projeto no Godot 4.8 e aguarde a importação. Entre no laboratório, inicie uma expedição, visite a sala especial e enfrente o Goliat. Confira se cada música toca e se repete normalmente.

Para repetir os testes pelo terminal, use o executável do Godot 4.8 a partir da pasta do projeto.

```powershell
godot --headless --script res://testes/som.gd
godot --headless --script res://testes/expedicao.gd
godot --headless --script res://testes/expedicao.gd -- --goliat
```

Se precisar recuperar uma arte antiga, copie o arquivo correspondente de `_arquivo` para seu caminho original. Para recuperar as músicas em WAV, restaure também as referências em `audio/som.gd` e ajuste o teste de áudio ao formato WAV.

Os saves existentes e a direção artística foram preservados. A próxima etapa prevista é a adaptação da tela e da interface para diferentes proporções no Windows.
