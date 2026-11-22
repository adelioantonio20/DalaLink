# Segurança e Prevenção de Fraudes — Não Te Errites

| Campo | Valor |
| :--- | :--- |
| **Versão** | 0.1.0 (Rascunho Fase 0) |
| **Responsável** | Agente 07 (QA e Segurança) + Agente 01 (Arquitectura) |
| **Escopo** | MVP (sem dinheiro real) + requisitos preparatórios para Fase 7 |

---

## 1. Modelo de Ameaças e Controlos (PRD Secção 8)

Todos os 10 vectores identificados no PRD possuem controlos técnicos explícitos desde a fundação:

| # | Ameaça / Vector | Controlo Obrigatório |
| :--- | :--- | :--- |
| **1** | **Manipulação de resultados** | Arquitectura 100% *server-authoritative*; resultado final calculado exclusivamente no servidor e gravado em `game_results`. |
| **2** | **Versões modificadas da app (APK adulterado)** | O servidor não confia em nenhuma validação do cliente; ofuscação de release Flutter (`--obfuscate`), verificação de versão mínima suportada e avaliação de **Google Play Integrity API**. |
| **3** | **Tentativas de alterar movimentos / forjar dado** | O cliente envia apenas intenções (`game:roll_dice`, `game:move_piece`); o servidor gera dados via CSPRNG (`crypto.randomInt`) e valida se o `pieceIndex` pertence ao conjunto de jogadas legais calculadas. |
| **4** | **Utilização de múltiplas contas** | Verificação obrigatória de telefone `+244` via OTP único (`phone_e164` UNIQUE); rate limiting por IP/telefone/dispositivo; telemetria de criação anómala no painel administrativo. |
| **5** | **Abandono intencional de partidas** | Registo de abandonos (`games_abandoned`), penalização desportiva/classificação e cooldown progressivo no matchmaking em caso de abandono repetido (parâmetros definidos pelo PO em `PO-007`). |
| **6** | **Perda de conexão** | Janela de reconexão controlada no servidor, snapshot completo via `game:sync_request`, timers exclusivos no servidor. |
| **7** | **Repetição de pedidos (Replay attacks)** | Números de sequência monotónicos (`expectedSeq`) em cada acção WebSocket, locks Redis por partida e `Idempotency-Key` em mutações REST críticas. |
| **8** | **Acesso não autorizado a contas** | Códigos OTP armazenados apenas como hash, expiração curta (ex.: 5 min), limite de tentativas (ex.: 5), JWT de curta duração, refresh tokens rotativos com detecção de reutilização e revogação de sessões. |
| **9** | **Manipulação de resultados financeiros (Fase 7)** | **Bloqueado no MVP.** Na futura Fase 7: livro razão imutável (partidas dobradas, inteiros sem float), escrow server-side, reconciliação diária, KYC/AML e auditoria externa obrigatória. |
| **10** | **Conluio entre jogadores** | Matchmaking público aleatório sem seleção manual de adversários; registo completo em `game_events` permitindo ao painel administrativo detectar padrões anómalos de vitórias/desistências repetidas entre os mesmos pares. |

---

## 2. Aleatoriedade (RNG) e Auditabilidade de Partidas

- **Proibido:** `Math.random()` em qualquer parte do motor de jogo.
- **Obrigatório:** Gerador criptograficamente seguro do SO no servidor (`node:crypto` -> `crypto.randomInt(1, 7)`).
- **Trilho de auditoria:** Cada lançamento de dado e cada movimento são gravados em `game_events` (append-only) com `game_id`, `seq`, `actor_user_id`, `timestamp` UTC e `payload_json`, permitindo reconstrução integral de qualquer partida contestada.

---

## 3. Segurança de Transporte, API e Administração

- **Cifra em trânsito:** HTTPS (TLS 1.2+/1.3) e WSS obrigatórios em `staging` e `production`.
- **Validação estrita de entrada:** DTOs tipados com validação de esquema e whitelist (rejeitar campos desconhecidos) em todos os endpoints REST e eventos WebSocket.
- **Rate Limiting (Redis):**
  - Pedido de OTP: limite estrito por número de telefone e por IP.
  - Endpoints REST gerais: limite por utilizador/IP.
  - Eventos WebSocket (especialmente `game:reaction`): throttling por socket.
- **Painel Administrativo:**
  - Autenticação separada (`admin_users`), passwords com **Argon2id**, suporte a MFA.
  - RBAC rigoroso (`SUPER_ADMIN`, `MODERATOR`, `SUPPORT`, `AUDITOR`).
  - Todas as acções administrativas (suspender conta, encerrar partida, resolver denúncia) gravam obrigatoriamente em `audit_logs`.

---

## 4. Gestão de Segredos e Protecção de Dados

- **Zero segredos no repositório:** Chaves JWT, credenciais PostgreSQL/Redis, API keys SMS/FCM e keystores Android são injectados exclusivamente via gestor de segredos / variáveis de ambiente de produção.
- **Protecção de dados pessoais (Angola):** Minimização de dados recolhidos (apenas o estritamente necessário para conta e jogo), cifra em repouso na base de dados e backups, política de privacidade clara em português e mascaramento de números de telefone nos logs técnicos.

---

## 5. Checklist de Segurança Pré-Lançamento (Gate da Fase 6)

- [ ] Nenhum segredo ou chave estática encontrada em scan automático do repositório.
- [ ] Testes negativos confirmam rejeição de jogadas fora de turno, movimentos ilegais, `seq` duplicado e payload adulterado.
- [ ] Rate limiting validado em OTP, login, salas e WebSockets.
- [ ] RBAC e `audit_logs` validados no painel administrativo.
- [ ] Auditoria de dependências (`npm audit` / análise de pacotes Flutter) sem vulnerabilidades críticas ou altas abertas.
- [ ] Zero endpoints ou simulações financeiras presentes na build de produção do MVP.
