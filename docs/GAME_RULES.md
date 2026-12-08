# Regras Oficiais do Jogo — Não Te Errites

| Campo | Valor |
| :--- | :--- |
| **Versão** | `1.0.0-official-po` — **APROVADO PELO PRODUCT OWNER** |
| **Data de Aprovação Final** | `2026-12-08` |
| **Tabuleiro Oficial** | **APROVADO** — Disposição Original da Imagem (**Anti-horário**), 80 casas + corredores `1..9` ([`BOARD_SPEC.json`](./BOARD_SPEC.json)) |
| **Regras Tradicionais (`R-06`..`R-20`)** | **APROVADAS PELO PO** (activas no `RuleSetConfig` oficial do motor de jogo) |
| **Conformidade Financeira** | MVP 100% gratuito, sem apostas nem dinheiro real (`ADR-005`) |

---

## 1. Princípios Técnicos Invariáveis

- **Autoridade 100% no servidor em partidas online:** O cliente envia apenas intenções (`game:roll_dice`, `game:move_piece`); o servidor calcula dados via CSPRNG (`crypto.randomInt`), valida movimentos e emite o estado autoritativo.
- **Replay determinístico:** Qualquer partida online é integralmente reconstruível a partir de `game_events` para auditoria e resolução de reclamações.
- **Modos jogáveis na App Android (`v0.8.0`):** Jogar vs IA (Bots), Passa-e-Joga Local (2J/4J no mesmo telemóvel) e Multiplayer Online P2P (WebSockets `/ws/game`).

---

## 2. Tabuleiro Oficial — APROVADO PELO PRODUCT OWNER

- **Orientação oficial:** **Disposição Original da Imagem (Anti-horário)**.
- **Formato:** Cruz simétrica em grelha `24 × 24` unidades ([`docs/BOARD_SPEC.json`](./BOARD_SPEC.json)).
- **4 Áreas de Base (cores limpas, sem escudos de clubes nem marcas de terceiros):**
  - **Azul (`BLUE`)** — Canto Superior Esquerdo → `FICHA` e Corredor Final no **Braço Superior**
  - **Vermelho (`RED`)** — Canto Superior Direito → `FICHA` e Corredor Final no **Braço Direito**
  - **Verde (`GREEN`)** — Canto Inferior Direito → `FICHA` e Corredor Final no **Braço Inferior**
  - **Roxo (`PURPLE`)** — Canto Inferior Esquerdo → `FICHA` e Corredor Final no **Braço Esquerdo**
- **Peças:** 4 peças por jogador (**16 peças no total**).
- **Percurso Principal:** **80 casas no total** (`4` segmentos de `20` casas numerados fielmente à imagem original no sentido **anti-horário**: `F`, `1..4`, `5` [esquina interna], `6..9`, `F`, `11..14`, `FICHA`, `16..19`).
- **Corredores Finais Individuais:** `4` corredores de **9 casas**, numerados de **`1` a `9`** (sem números romanos).
- **Área Central (`META`):** Quadrado central `4 × 4` (passo 85).

---

## 3. Regras Oficiais Aprovadas pelo Product Owner (`v1.0.0-official-po`)

| Código | Regra | Definição Oficial Aprovada |
| :--- | :--- | :--- |
| **R-06** | Dados | **1 dado** de 6 faces (`1` a `6`). |
| **R-07** | Saída da base | Uma peça na base só sai para a casa `F` de partida ao tirar **`6`**. |
| **R-08** | Jogadas extras e penalização | Ganha nova jogada ao tirar **`6`**, ao **capturar («erritar»)** uma peça adversária ou ao colocar uma peça na **`META`**. Ao tirar **três `6` consecutivos**, perde a vez. |
| **R-09** | Casas seguras | As **8 casas `F`** e as **4 casas `FICHA`** são seguras (peças estacionadas nestas 12 casas não podem ser capturadas). |
| **R-10** | Captura («Erritar / Comer») | Ao cair numa casa normal ocupada por 1 peça adversária, a peça adversária regressa à base. Captura é **opcional** (o jogador escolhe livremente entre as suas peças legais). |
| **R-11** | Múltiplas peças / Barreiras | **2 ou mais peças da mesma cor** na mesma casa protegem-se entre si (não podem ser capturadas), mas **não bloqueiam** a passagem de adversários. |
| **R-12** | Obrigatoriedade de mover | Havendo movimento legal, é obrigatório mover uma peça; não havendo, o turno passa automaticamente. |
| **R-13** | Corredor final (`1–9`) e `META` | Entrada **livre** no corredor final (não exige captura prévia). A entrada na **`META`** exige lançamento **exacto** (se exceder, a peça não pode mover — sem ricochete). |
| **R-14** | 2 Jogadores | Cantos diametralmente opostos: **Azul** vs **Verde** (4 peças cada). |
| **R-15** | 4 Jogadores | Todos contra todos na ordem anti-horária (**Azul → Roxo → Verde → Vermelho**). A partida termina imediatamente quando o **1.º jogador** coloca as 4 peças na `META`, com pódio (2.º–4.º) ordenado pelo progresso. |
| **R-16** | Vitória | Primeiro jogador a colocar **todas as 4 peças** na `META` central (ou último activo em caso de desistência). |
| **R-17..R-20** | Tempos online e reconexão | Turno de **25 segundos** (servidor), eliminação após **3 timeouts consecutivos**, janela de reconexão de **90 segundos**. |

---

## 4. Registo de Aprovação Formal

- **Tabuleiro digital (`BOARD_SPEC.json` — Disposição Original Anti-horário):** **APROVADO** (`2026-11-22`)
- **Regras oficiais (`R-06` a `R-20`, `v1.0.0-official-po`):** **APROVADAS PELO PRODUCT OWNER** (`2026-12-08`)
