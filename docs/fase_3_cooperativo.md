# Fase 3 — Cooperativo

## Implementado

- Os inimigos comuns já escolhiam o jogador vivo mais próximo, com reavaliação a cada 1,1 s e margem de troca de 28%. O teste cooperativo agora verifica a escolha, a margem e a troca quando um jogador cai. A minhoca mantém o alvo durante a captura. O Goliat mantém sua seleção própria.
- A posição de jogadores e réplicas usa uma reserva de 100 ms de amostras. Mudanças grandes de posição reiniciam a trilha para evitar arrastar a imagem entre salas.
- Os estados do mundo usam IDs existentes, diferenças por campo e referências periódicas repetidas. O conteúdo é serializado em bytes e comprimido quando há redução. A simulação de combate continua no anfitrião.
- Os controles do convidado são enviados em mudanças, até 30 vezes por segundo, com atualização periódica enquanto permanecem iguais.
- Pausa e janelas de bancada e mercador bloqueiam os comandos locais no cooperativo. O mundo continua para os demais. No modo solo, a pausa continua congelando o jogo.
- O painel F6 fica centralizado e oferece cópia do IP informado ao criar a sala e do código. A ausência de resposta e a entrada de IP inválido recebem uma mensagem específica.
- Foi corrigida a criação dos rótulos sobre os jogadores no cooperativo.
- O convidado continua gravando seiva, itens rápidos e pets no próprio arquivo de laboratório. O teste exercita compra, incubação, equipamento e gravação, além do recebimento de seiva.

## Arquivos principais

- `mundo/cooperativo.gd` e `mundo/espelho.gd` — integração, apresentação e reserva de réplicas de inimigos comuns.
- `mundo/interpolacao.gd` e `mundo/fluxo_estado.gd` — amostras de posição e formato dos estados.
- `interface/painel.gd`, `interface/mercador.gd`, `mundo/bancadas.gd` e `personagem/besouro.gd` — pausa e comandos locais.
- `testes/cooperativo.gd` e `testes/cooperativo_fase_3.gd` — percurso cooperativo e testes dos estados.

## Validação

Dois processos Godot 4.8 concluíram o percurso local com anfitrião e convidado. Os testes verificaram alvos, pausa, passagem conjunta e persistência do convidado. Também passaram os testes de laboratório, expedição, tela, bancadas, feira, terrário, vida, resgate e combate.

Em uma execução da primeira horda, os estados completos somaram 15.032 bytes em `Variant` e o formato binário com diferenças somou 8.933 bytes. A redução nessa amostra foi de aproximadamente 41%, sem contar o restante das mensagens e os cabeçalhos de transporte. O resultado varia conforme a cena.

O teste unitário simula atraso de 40 ms na entrega e perda de duas amostras. A conexão entre dois computadores e o comportamento visual com latência real de aproximadamente 80 ms ainda precisam ser conferidos. O Godot registrou um aviso de leitura de certificados neste ambiente.

## Pendências

- Mensagens distintas para código incorreto, sala cheia, anfitrião em expedição e versão incompatível ainda não foram implementadas.
- A etapa de proteção de inventário e tentativas de acesso permanece pendente.
- A conexão sem VPN permanece apenas como proposta futura.

## Como testar

Abra o projeto no Godot 4.8. Em dois computadores, use F6 no laboratório, crie uma sala e entre com a mesma versão do jogo. Confiram a pausa local, os pets, a passagem conjunta e os alvos durante uma horda.

Para executar o teste de estados no terminal, use

```powershell
godot --headless --script res://testes/cooperativo_fase_3.gd
```

O teste `testes/cooperativo.gd` pode ser executado em dois processos com `--host` no primeiro e sem esse argumento no segundo. Ele usa arquivos temporários próprios para não alterar o progresso normal.
