# Design System e Identidade Visual — Não Te Errites (Fase 1)

| Campo | Valor |
| :--- | :--- |
| **Versão** | `1.0.0` (Entregável Fase 1 — Para Aprovação do Product Owner) |
| **Responsável** | Agente 05 (UI/UX) + Agente Coordenador |
| **Plataforma Alvo** | Android-first (Flutter Material 3), preparado para iOS |
| **Mercado** | Angola (PT, ecrãs de 5.5" a 6.8", dispositivos de entrada e intermédios, alta legibilidade) |

---

## 1. Identidade Visual e Princípios de Design

O **Não Te Errites** traduz o calor social do jogo tradicional angolano de mesa para uma experiência mobile limpa, moderna e imediata:

1. **Tabuleiro é o protagonista:** Alto contraste, bordas nítidas e números legíveis (`1..19`, `F`, `FICHA`, `1..9`) sem ruído visual nem marcas de terceiros.
2. **Simplicidade para todos os níveis de literacia digital:** Acções principais com rótulos claros em português (*Jogar Agora*, *Criar Sala*, *Entrar numa Sala*), ícones intuitivos e zonas de toque mínimas de **48 × 48 dp**.
3. **Desempenho em Android de entrada:** Evitar efeitos pesados de desfoque (`BackdropFilter`) durante animações de partida; privilegiar cores sólidas, sombras leves e renderização directa (`CustomPainter`) para manter **60 fps**.
4. **Resiliência visual de rede:** Indicadores claros de ligação (*Online*, *A reconectar...*, *Offline*) visíveis sem assustar o utilizador.
5. **Conformidade MVP (Sem dinheiro real):** É **estritamente proibido** incluir ícones de carteira, saldos em `AOA`, botões de depósito/levantamento ou linguagem de apostas em qualquer ecrã do MVP.

---

## 2. Paleta de Cores Oficial (Tokens Flutter)

### 2.1. Cores Oficiais do Tabuleiro (Aprovadas em `ADR-006`)
| Jogador / Área | Cor Primária | Fundo Suave (Corredor/Slot) | Contorno / Texto Escuro |
| :--- | :--- | :--- | :--- |
| **Azul (`BLUE`)** — Sup. Esq. | `#0284C7` | `#E0F2FE` | `#0369A1` |
| **Vermelho (`RED`)** — Sup. Dir. | `#DC2626` | `#FEE2E2` | `#991B1B` |
| **Verde (`GREEN`)** — Inf. Dir. | `#16A34A` | `#DCFCE7` | `#166534` |
| **Roxo (`PURPLE`)** — Inf. Esq. | `#7E22CE` | `#F3E8FF` | `#581C87` |

### 2.2. Cores da Marca e Interface (UI)
| Token | Hex | Utilização |
| :--- | :--- | :--- |
| `brandPrimary` | `#0F172A` | Cabeçalhos, navegação principal, alto contraste |
| `brandAccent` | `#F59E0B` | Acção principal (*Jogar Agora*, destaque de turno activo, coroa de vencedor) |
| `brandAccentPressed` | `#D97706` | Estado pressionado do botão primário |
| `surfaceCanvas` | `#F8FAFC` | Fundo geral dos ecrãs (modo claro limpo) |
| `surfaceCard` | `#FFFFFF` | Cartões de sala, histórico, perfil e tabuleiro |
| `surfaceBoardFrame` | `#111827` | Moldura estrutural e linhas do tabuleiro |
| `textPrimary` | `#0F172A` | Títulos e texto principal |
| `textSecondary` | `#475569` | Descrições, subtítulos, metadados |
| `borderSubtle` | `#E2E8F0` | Divisórias de cartões e listas |
| `statusOnline` | `#16A34A` | Jogador pronto / ligação estável |
| `statusReconnecting` | `#F59E0B` | Aviso de reconexão automática |
| `statusError` | `#DC2626` | Erros de validação / jogador desconectado |

---

## 3. Tipografia

- **Família principal:** `Plus Jakarta Sans` (com fallback nativo Android `Roboto`).
- **Números do tabuleiro e temporizadores:** Sempre com `FontFeature.tabularFigures()` (`tabular-nums`) para evitar saltos horizontais durante contagens regressivas.

| Estilo | Tamanho | Peso | Uso |
| :--- | :--- | :--- | :--- |
| `displayTitle` | `24 sp` | `800` | Títulos de ecrã e boas-vindas no Lobby |
| `sectionTitle` | `18 sp` | `700` | Cabeçalhos de secção e nome de sala |
| `bodyMedium` | `14 sp` | `500` | Textos gerais e instruções |
| `labelButton` | `15 sp` | `700` | Botões de acção principal |
| `caption` | `12 sp` | `500` | Metadados, timestamps, indicadores de estado |
| `boardCell` | Escalável (`24×24`) | `800` | Números `1–19`, `F`, `FICHA` e corredores `1–9` |

---

## 4. Espaçamento, Bordas e Ergonomia Android

- **Grelha base:** múltiplos de `4 dp` (`4, 8, 12, 16, 20, 24, 32`).
- **Margem lateral padrão:** `16 dp` (ecrãs gerais) e `8 dp` (ecrã de partida para maximizar a largura útil do tabuleiro quadrado `1:1`).
- **Altura mínima de botões:** `52 dp` (primários) e `48 dp` (secundários/ícones).
- **Raios de canto:** Cartões `16 dp`, botões `14 dp`, chips `999 dp` (pill), moldura do tabuleiro `12 dp`.

---

## 5. Componentes Principais do Ecrã de Partida

1. **Barra Superior Compacta:** Indicador de modo (`2J` / `4J`), código da sala (se privada), qualidade da rede (ping/estado), botão de som e menu de opções (regras/desistir/denunciar).
2. **Cartões de Jogadores (Topo e Base):** 2 cartões acima do tabuleiro (`Azul`, `Vermelho`) e 2 abaixo (`Roxo`, `Verde`) espelhando exactamente os 4 cantos das bases; anel dourado animado + barra de temporizador no jogador do turno activo.
3. **Tabuleiro Oficial (`1:1`, 80 casas — Disposição Original Anti-horário):**
   - Exactamente alinhado com [`docs/BOARD_SPEC.json`](./BOARD_SPEC.json).
   - Peças com sombra de profundidade e halo pulsante apenas nas peças com jogada legal devolvidas pelo servidor.
4. **Controlo Inferior de Jogada:**
   - Botão central táctil do **Dado** (apenas activo no turno do utilizador; resultado exibido somente após resposta `game:dice_rolled` do servidor).
   - Barra lateral compacta de **Reacções Rápidas** (emojis + frases curtas predefinidas em português: *"Boa jogada!"*, *"Calma!"*, *"Não te errites!"*, *"Quase!"*).
5. **Banner de Reconexão Automática:** Faixa discreta no topo do tabuleiro (*«Ligação instável — A reconectar ao servidor...»*) com re-hidratação transparente ao regressar.

---

## 6. Mapeamento Directo para Flutter (Fase 2)

Na Fase 2 (`mobile/lib/core/theme/`), este Design System será codificado directamente em:
- `app_colors.dart` (constantes exactas da Secção 2)
- `app_typography.dart` (escala da Secção 3)
- `app_theme.dart` (`ThemeData` Material 3 pronto para Android e iOS)
- `board_painter.dart` (renderizador fiel ao `BOARD_SPEC.json` aprovado)
