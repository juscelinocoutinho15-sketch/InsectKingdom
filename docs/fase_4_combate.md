# Fase 4 — Combate

## Implementado

- Os acertos confirmados têm uma pausa de 50 ms na ação do atacante, faíscas, número de dano e tremor breve da câmera local. Inimigos comuns recebem empurrão e atordoamento curto. O Goliat preserva suas transições.
- O alcance considera a forma de colisão do alvo e verifica a passagem livre até o contato. O contra-ataque durante a captura pela minhoca continua possível.
- Esquiva e bloqueio cancelam a recuperação quando disponíveis. A investida ganha recuperação adicional ao errar.
- Os três golpes básicos têm alcance, abertura, dano e duração próprios. A estocada avança 72 pixels quando há espaço.
- O casco consome guarda. Um bloqueio bem cronometrado anula o dano, recupera guarda e atordoa inimigos comuns. O bloqueio comum reduz o dano e consome guarda. A barra aparece durante o uso e a recuperação.
- Os parâmetros ficam em `personagem/habilidades/*.tres`. O kit `kit_besouro.tres` reúne as ações e pode ser substituído no nó de combate.
- `personagem/pose_combate.gd` converte o tempo da ação em quadros visuais. A simulação permanece em `personagem/combate.gd`.
- No cooperativo, a guarda é apresentada a partir do estado do anfitrião. Os números de dano dos inimigos também aparecem nas réplicas.

## Valores iniciais

| Ação | Dano | Alcance | Duração |
| --- | ---: | ---: | ---: |
| Golpe | 20 | 117 px | 0,50 s |
| Varrida | 18 | 124 px | 0,47 s |
| Estocada | 28 | 146 px | 0,58 s |
| Investida | 35 | 78 px ao longo do avanço | 0,50 s |
| Impacto | 20–80 | 100–225 px | 0,50 s após soltar |

Os valores são ajustes iniciais para teste. O bloqueio comum reduz 70% do dano enquanto há guarda. A janela perfeita dura até 80 ms após o fechamento do casco.

## Verificação

O teste `testes/combate.gd` cobre alcance pela forma, contato único, reação, sequência de golpes, cancelamento, guarda, recarga e impacto. Os testes de expedição e bancadas também verificam a integração.

Na cópia isolada com Godot 4.8, passaram os testes de combate, expedição, Goliat, minhoca, mercador, laboratório, interface e recursos. Dois processos concluíram o percurso cooperativo local. A exportação PCK para Windows terminou com 166.495.724 bytes. O ambiente registrou um aviso de leitura do repositório de certificados do Windows.

```powershell
godot --headless --script res://testes/combate.gd
godot --headless --script res://testes/expedicao.gd
```

Para avaliar o peso dos golpes, teste em uma sala da expedição. Compare os três golpes, tente bloquear no instante do contato e erre uma investida. O ajuste de sensação em uma partida curta ainda depende de avaliação visual e de controle.
