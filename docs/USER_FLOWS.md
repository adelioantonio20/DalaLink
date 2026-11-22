# Fluxos de Utilização e Wireframes Funcionais — Não Te Errites (Fase 1)

| Campo | Valor |
| :--- | :--- |
| **Versão** | `1.0.0` (Entregável Fase 1 — Para Aprovação do Product Owner) |
| **Responsável** | Agente 05 (UI/UX) + Agente Coordenador |
| **Referência PRD** | Secções 3.1 a 3.6 (`RF01` a `RF13`) |
| **Protótipo Navegável** | `prototipo_ui_ux_fase1.html` (artefacto interactivo Android-first) |

---

## 1. Mapa Global de Navegação (MVP Sem Dinheiro Real)

```mermaid
flowchart TD
    SPLASH["Splash / Verificação de Sessão"]
    AUTH["Login por Telefone (+244)"]
    OTP["Verificação Código OTP (6 dígitos)"]
    PROFILE_SETUP["Configurar Nome de Utilizador (1.º acesso)"]
    LOBBY["Lobby Principal"]

    MM["Matchmaking Público (2J ou 4J)"]
    CREATE_ROOM["Criar Sala Privada (2J ou 4J)"]
    JOIN_ROOM["Entrar numa Sala (Código / Link)"]
    WAIT_ROOM["Sala de Espera (Ready + Countdown)"]
    GAME["Ecrã de Partida (Tabuleiro 80 Casas Anti-horário)"]
    RESULT["Resumo & Resultado da Partida"]

    RANK["Classificação Geral"]
    HIST["Histórico de Partidas"]
    PROF["Perfil, Bloqueios e Denúncias"]
    SETTINGS["Definições (Som, Notificações, Sessões)"]

    SPLASH -->|Sem sessão| AUTH
    SPLASH -->|Sessão válida + Partida activa| GAME
    SPLASH -->|Sessão válida| LOBBY

    AUTH --> OTP
    OTP -->|Nova conta| PROFILE_SETUP --> LOBBY
    OTP -->|Conta existente| LOBBY

    LOBBY -->|Jogar Agora| MM --> WAIT_ROOM
    LOBBY -->|Criar Sala| CREATE_ROOM --> WAIT_ROOM
    LOBBY -->|Entrar numa Sala| JOIN_ROOM --> WAIT_ROOM
    WAIT_ROOM -->|Todos prontos + 3..2..1| GAME
    GAME --> RESULT --> LOBBY

    LOBBY --> RANK
    LOBBY --> HIST
    LOBBY --> PROF
    LOBBY --> SETTINGS
```

---

## 2. Detalhe dos Ecrãs e Estados Críticos

### 2.1. Autenticação por Telefone e OTP (`RF01`, `RF02`)
- **Ecrã 1 — Telefone:** Prefixo fixo `+244` (Angola), validação imediata de 9 dígitos (ex.: `923 000 000`), botão *«Receber Código SMS»*.
- **Ecrã 2 — Código OTP:** 6 caixas numéricas grandes, temporizador de reenvio (`60s`), feedback claro de código inválido ou expirado.
- **Ecrã 3 — Primeiro Acesso:** Escolha de nome de utilizador único e avatar opcional (pode saltar e editar depois).
- **Recuperação de Sessão Activa:** Se o utilizador tinha uma partida em curso antes de fechar a app ou perder rede, o servidor devolve `activeGameId` em `GET /api/v1/users/me` e a app oferece regresso imediato à partida.

### 2.2. Lobby Principal (`PRD 3.2`)
Apresenta de forma limpa todas as 8 funções exigidas pelo PRD:
1. **Jogar Agora** (CTA principal em destaque — abre escolha rápida `2 Jogadores` ou `4 Jogadores`).
2. **Criar Sala** (cria sala privada com código curto de 6 caracteres + botão partilhar link via WhatsApp/SMS).
3. **Entrar numa Sala** (introduzir código de 6 caracteres ou abrir via deep link de convite).
4. **Convidar Amigos** (partilha de convite para instalar/entrar).
5. **Classificação Geral** (top jogadores e posição pessoal).
6. **Histórico** (partidas concluídas, adversários, resultado e duração).
7. **Perfil** (avatar, nome, estatísticas, lista de utilizadores bloqueados).
8. **Definições** (som, vibração, notificações de turno, gerir sessões activas, termos e privacidade, terminar sessão).

### 2.3. Salas Privadas e Sala de Espera (`RF04`, `RF05`)
- Mostra **2 ou 4 lugares** com as cores oficiais (**Azul, Vermelho, Verde, Roxo**).
- Em 2 jogadores, os lugares activos ocupam cantos opostos (**Azul** e **Verde**).
- Cada jogador alterna o estado **Pronto** (`room:ready`).
- O anfitrião pode copiar/partilhar o código ou cancelar a sala antes do início.
- Quando todos estão prontos, o servidor inicia contagem regressiva sincronizada (`3, 2, 1`) e transita todos os clientes para o ecrã de partida.

### 2.4. Ecrã de Partida e Reconexão (`RF06`–`RF10`)
- **Tabuleiro central:** Disposição Original da Imagem (**Anti-horário**, 80 casas + corredores `1..9` + 4 bases + `META`).
- **Fluxo de turno server-authoritative:**
  1. Servidor assinala jogador da vez + `turnDeadlineUtc`.
  2. Jogador toca no dado -> cliente envia `game:roll_dice`.
  3. Servidor devolve `game:dice_rolled` com `diceValue` + `legalPieceIndexes`.
  4. Cliente anima o dado e destaca apenas as peças autorizadas pelo servidor.
  5. Jogador toca numa peça destacada -> cliente envia `game:move_piece`.
  6. Servidor valida e difunde `game:move_applied` a todos os jogadores.
- **Reacções rápidas (`PO-006`):** Emojis e mensagens predefinidas curtas (sem chat de texto livre no MVP) com limite anti-spam.
- **Queda de rede / Reconexão (`RF10`):** Banner amarelo no topo (*«A reconectar à partida...»*), bloqueio temporário de toques duplicados e restauro automático completo via `game:state_snapshot` assim que a ligação volta.

### 2.5. Moderação, Bloqueio e Denúncia (`PRD 3.1`)
- A partir do menu de partida ou do histórico, o jogador pode **Bloquear** ou **Denunciar** um adversário (categorias: *Suspeita de batota*, *Abandono intencional*, *Comportamento abusivo*, *Erro técnico*), criando um registo em `reports` associado ao `gameId` para análise no Painel Administrativo.
