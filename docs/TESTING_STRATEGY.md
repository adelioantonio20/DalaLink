# Estratégia de Testes e Garantia de Qualidade — Não Te Errites

| Campo | Valor |
| :--- | :--- |
| **Versão** | 0.1.0 (Rascunho Fase 0) |
| **Responsável** | Agente 07 (QA e Segurança) + Agentes 02, 03, 04 |
| **Princípio** | Nenhuma funcionalidade é considerada concluída sem testes automatizados e validação funcional |

---

## 1. Pirâmide de Testes

| Camada | Escopo | Ferramentas Previstas | Meta |
| :--- | :--- | :--- | :--- |
| **1. Testes Unitários (Game Engine)** | Regras puras em `game-engine/`, lançamentos, capturas, bloqueios, chegada exacta, vitória 2J e 4J | Jest / Vitest (TypeScript) | **100% de cobertura** de ramos críticos das regras aprovadas |
| **2. Testes de Propriedades / Fuzzing** | Milhares de partidas simuladas aleatoriamente validando invariantes (conservação de peças, ausência de deadlock, determinismo no replay) | fast-check / harness determinístico | 10.000+ partidas simuladas sem violação de invariante |
| **3. Testes de Integração (Backend)** | Auth OTP, salas, matchmaking, persistência PostgreSQL, locks e filas Redis, Admin RBAC | Jest + Supertest + PostgreSQL/Redis em Docker | Todos os fluxos críticos e casos de erro cobertos |
| **4. Testes de Tempo Real & Caos de Rede** | Partidas completas 2J e 4J via WebSockets com quedas de ligação a meio do turno, reconexões, mensagens duplicadas/fora de ordem e timeouts | Clientes WS automatizados | Zero dessincronizações ou estados corrompidos |
| **5. Testes Mobile (Flutter)** | Widgets, gestão de estado, cliente WS, fluxos principais em Android | `flutter test`, `integration_test` | Fluxos essenciais verdes em CI |
| **6. Testes de Carga** | Salas simultâneas, picos de matchmaking e broadcast WebSocket | k6 / Artillery | Latência estável e sem fuga de memória sob carga alvo |
| **7. Testes em Dispositivos Reais & Piloto** | Matriz de dispositivos Android (gama baixa 2 GB RAM, intermédia e topo) + rede móvel 3G/4G simulada | Dispositivos físicos + throttling de rede | 60fps fluídos no tabuleiro e reconexão limpa |

---

## 2. Testes Negativos e Anti-Batota (Obrigatórios)

O conjunto de testes automatizados deve explicitamente tentar quebrar o servidor e verificar rejeição segura em todos os casos:
- Jogador A tenta lançar o dado ou mover durante o turno do Jogador B.
- Jogador tenta enviar `diceValue` ou posição de destino arbitrária no payload.
- Jogador tenta mover uma peça bloqueada ou cujo movimento é ilegal segundo `docs/GAME_RULES.md`.
- Jogador envia o mesmo `game:move_piece` duas vezes em paralelo (condição de corrida -> bloqueada por lock Redis + `expectedSeq`).
- Jogador não pertencente à sala tenta subscrever ou enviar comandos para o `gameId` de terceiros.
- Tentativa de brute-force no código OTP ou acesso a `/api/v1/admin/*` com token de jogador comum.

---

## 3. Matriz de Rastreabilidade — Critérios de Aceitação do MVP (PRD Secção 11)

| Critério do MVP | Tipo de Verificação | Estado |
| :--- | :--- | :--- |
| Utilizador consegue criar conta e iniciar sessão | Integração + E2E Flutter | Pendente |
| Criar e entrar em salas privadas (código / convite) | Integração + E2E Flutter | Pendente |
| Partida completa de 2 jogadores | E2E WebSocket + Dispositivos reais | Pendente |
| Partida completa de 4 jogadores | E2E WebSocket + Dispositivos reais | Pendente |
| Regras tradicionais respeitadas integralmente pelo motor | Unitários + Property tests + Validação PO | Pendente |
| Movimentos sincronizados em tempo real | Testes WS multi-cliente | Pendente |
| Desconexão e reconexão tratadas correctamente | Testes de caos de rede + Rede 3G/4G real | Pendente |
| Resultados calculados exclusivamente no servidor | Revisão de código + Testes anti-batota + Replay | Pendente |
| Histórico de partidas guardado e consultável | Integração PostgreSQL + E2E Flutter | Pendente |
| Painel administrativo funcional | E2E Admin Web + Testes RBAC | Pendente |
| Zero erros críticos conhecidos e testes de segurança aprovados | Relatório de Qualidade da Fase 6 | Pendente |
