# Regras Oficiais do Jogo — Não Te Errites

| Campo | Valor |
| :--- | :--- |
| **Versão** | `0.3.0` — Tabuleiro oficial **APROVADO**; regras dinâmicas mantidas **configuráveis e pendentes de confirmação final do PO** |
| **Tabuleiro Oficial** | **APROVADO PELO PO** — Disposição Original da Imagem (**Anti-horário**), 80 casas + corredores `1..9` ([`BOARD_SPEC.json`](./BOARD_SPEC.json)) |
| **Regras Tradicionais Dinâmicas (`R-06`..`R-20`)** | **CONFIGURÁVEIS / PENDENTES DE APROVAÇÃO FINAL DO PO** (nunca hardcoded ou inventadas) |
| **Decisões relacionadas** | `ADR-006`, `ADR-007`, `PO-001`, `PO-002`, `PO-003`, `PO-007` em [`DECISIONS.md`](../DECISIONS.md) |

> [!CAUTION]
> **Condição Explícita do Product Owner (Fase 3):**
> A estrutura técnica do Motor de Jogo deve manter **configuráveis e pendentes de aprovação** todas as regras tradicionais ainda não confirmadas pelo Product Owner. **É estritamente proibido inventar ou fixar de forma definitiva** condições de saída da base/FICHA, capturas, jogadas extras, bloqueios ou penalizações.

---

## 1. Princípios Técnicos Invariáveis (Aprovados)

- **Autoridade 100% no servidor:** O cliente mobile envia apenas intenções (`game:roll_dice`, `game:move_piece`); o servidor calcula dados, valida movimentos e emite o estado autoritativo.
- **Aleatoriedade segura e auditável:** Todos os lançamentos de dados utilizam CSPRNG no servidor (`crypto.randomInt`) e são registados em `game_events`.
- **Replay determinístico:** Qualquer partida pode ser integralmente reconstruída a partir de `game_events` para auditoria e resolução de reclamações.
- **Modelo P2P:** A plataforma actua como intermediária tecnológica que conecta jogadores; nenhuma funcionalidade financeira/aposta existe no MVP.

---

## 2. Tabuleiro Oficial — APROVADO PELO PRODUCT OWNER

Aprovado visualmente através do protótipo digital (`tabuleiro_nao_te_errites.html`) com base na imagem de referência:

- **Orientação oficial:** **Disposição Original da Imagem (Anti-horário)**.
- **Formato:** Cruz simétrica em grelha `24 × 24` unidades ([`docs/BOARD_SPEC.json`](./BOARD_SPEC.json)).
- **4 Áreas de Base (cores limpas, sem escudos de clubes nem marcas de terceiros):**
  - **Azul (`BLUE`)** — Canto Superior Esquerdo → `FICHA` e Corredor Final no **Braço Superior**
  - **Vermelho (`RED`)** — Canto Superior Direito → `FICHA` e Corredor Final no **Braço Direito**
  - **Verde (`GREEN`)** — Canto Inferior Direito → `FICHA` e Corredor Final no **Braço Inferior**
  - **Roxo (`PURPLE`)** — Canto Inferior Esquerdo → `FICHA` e Corredor Final no **Braço Esquerdo**
- **Peças:** 4 peças por jogador (**16 peças no total**).
- **Percurso Principal:** **80 casas no total** (`4` segmentos simétricos de `20` casas numerados fielmente à imagem original no sentido **anti-horário**: `F`, `1..4`, `5` [esquina interna], `6..9`, `F`, `11..14`, `FICHA`, `16..19`).
  - **8 casas `F`** coloridas (2 por cor).
  - **4 casas `FICHA`** coloridas nas extremidades dos 4 braços.
- **Corredores Finais Individuais:** `4` corredores de **9 casas**, numerados de **`1` a `9`** (substituindo `I–IX` e corrigindo o erro tipográfico `VI` → `4` no braço direito da foto física).
- **Área Central (`META`):** Quadrado central `4 × 4` onde chegam as peças após a casa `9` do corredor final.

---

## 3. Matriz de Regras Configuráveis (Pendentes de Confirmação Final do PO)

Na Fase 3, o Motor de Jogo implementará estas dimensões através de um objecto **`RuleSetConfig` versionado e explicitamente marcado como `PENDING_PO_CONFIRMATION`**, permitindo que o Product Owner confirme ou ajuste qualquer parâmetro sem reescrever a arquitectura do motor.

| Código | Dimensão de Regra | Parâmetro no `RuleSetConfig` | Estado de Aprovação |
| :--- | :--- | :--- | :--- |
| **R-06** | Número e tipo de dados | `diceCount`, `diceSides` | **Pendente de confirmação do PO** |
| **R-07** | Condição de saída da base / entrada na casa `F` ou `FICHA` | `baseExitRollValues[]`, `entryCellType` | **Pendente de confirmação do PO** |
| **R-08** | Jogadas extras e penalizações por lançamentos repetidos | `extraTurnOnRollValues[]`, `extraTurnOnCapture`, `extraTurnOnGoal`, `maxConsecutiveBonusRolls`, `consecutiveRollPenalty` | **Pendente de confirmação do PO** |
| **R-09** | Comportamento exacto das casas `F` e `FICHA` (segurança / coexistência) | `safeCellTypes[]` | **Pendente de confirmação do PO** |
| **R-10** | Regras de captura («erritar / comer») e obrigatoriedade | `captureEnabled`, `captureMandatory`, `capturedPieceDestination` | **Pendente de confirmação do PO** |
| **R-11** | Múltiplas peças na mesma casa / barreiras / bloqueios | `stackingPolicy`, `barrierBlocksOpponents`, `barrierImmunity` | **Pendente de confirmação do PO** |
| **R-12** | Obrigatoriedade de mover quando há jogada legal | `mandatoryMoveIfAvailable` | **Pendente de confirmação do PO** |
| **R-13** | Condição de entrada no corredor final (`1..9`) e entrada na `META` | `requireCaptureBeforeCorridor`, `exactRollRequiredForGoal`, `bounceOnOvershoot` | **Pendente de confirmação do PO** |
| **R-14** | Posicionamento em 2 jogadores | `twoPlayerSeats` (ex.: cantos opostos `BLUE` vs `GREEN`) | **Pendente de confirmação do PO** |
| **R-15** | Modalidade de 4 jogadores (individual vs duplas e encerramento) | `fourPlayerTeamMode`, `finishMode` (`FIRST_WINNER` vs `FULL_PODIUM`) | **Pendente de confirmação do PO** |
| **R-16** | Condição final de vitória | `piecesRequiredToWin` | **Pendente de confirmação do PO** |
| **R-17..R-20** | Temporizadores de turno, inactividade, reconexão e desistência | `turnTimeoutSec`, `timeoutAction`, `maxConsecutiveTimeouts`, `reconnectGraceSec`, `forfeitPolicy` | **Pendente de confirmação do PO** |

---

## 4. Contrato Técnico da Máquina de Estados (Fase 3 — Agente 04)

```text
Estado(t) + AcçãoValidada(jogador, tipo, payload, rngServer) + RuleSetConfig -> { NovoEstado(t+1), Eventos[], ResultadoFinal? }
```

- Nenhuma regra listada na Secção 3 poderá ser assumida como definitiva em produção sem a flag `rulesApprovedByPo: true` registada neste documento.
- Os testes automatizados da Fase 3 validarão a **infraestrutura do motor** (topologia de 80 casas anti-horário, corredores `1..9`, invariantes de integridade, validação server-side, RNG auditável, replay determinístico) e testarão múltiplos perfis de `RuleSetConfig` para comprovar a configurabilidade sem hardcoding.

---

## 5. Registo de Aprovações do Product Owner

- **Tabuleiro digital (`BOARD_SPEC.json` + Disposição Original Anti-horário):** **APROVADO** (2026-11-22)
- **Regras dinâmicas (`R-06` a `R-20`):** `[PENDENTE DE CONFIRMAÇÃO FINAL DO PO]`
