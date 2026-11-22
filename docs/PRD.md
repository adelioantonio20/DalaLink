# NÃO TE ERRITES — Product Requirements Document (PRD) V1.0

| Campo | Valor |
| :--- | :--- |
| **Versão** | 1.0 — Documento inicial |
| **Estado** | Em definição e preparação para desenvolvimento |
| **Mercado** | Angola (operação inicialmente nacional) |
| **Plataforma inicial** | Android |
| **Plataforma futura** | iOS |
| **Modelo** | Multiplayer P2P — Player vs Player (2 ou 4 jogadores) |
| **Modelo de jogo** | Tradicional com melhorias digitais |
| **Responsável pelo produto** | Founder / Product Owner |
| **Execução tecnológica** | Google Gemini + Antigravity |

> [!IMPORTANT]
> **Princípio de Desenvolvimento:** Primeiro construir um jogo online completo e fiável, **sem dinheiro real**; depois desenvolver a componente financeira, apenas após validação jurídica e regulatória. A carteira, apostas e prémios **não devem ser simulados** como se fossem operações financeiras reais.

---

## 1. Visão do Produto

### 1.1. Resumo Executivo
O **Não Te Errites** é uma plataforma digital que pretende transportar para o ambiente online o tradicional jogo angolano conhecido como «Não Te Errites».

A solução permitirá que jogadores participem em partidas multiplayer através dos seus smartphones, sem necessidade de estarem fisicamente no mesmo local.

Modalidades principais:
- Partidas entre **dois jogadores**.
- Partidas entre **quatro jogadores**.

O produto terá como elemento diferenciador a possibilidade de os jogadores desafiarem amigos ou encontrarem adversários disponíveis através de matchmaking.

A visão comercial contempla a possibilidade de apostas monetárias entre participantes, com retenção dos valores, apuramento automático do vencedor e distribuição dos prémios, mediante prévia validação jurídica, regulatória e operacional (ver [`LEGAL_COMPLIANCE_AO.md`](./LEGAL_COMPLIANCE_AO.md)).

### 1.2. Problema Identificado
Actualmente, muitos jogadores praticam o Não Te Errites presencialmente, deslocando-se a locais próximos das suas residências para encontrar adversários. Este modelo apresenta limitações:
- Dependência da disponibilidade física dos adversários.
- Necessidade de deslocação.
- Limitação geográfica.
- Dificuldade em organizar partidas com amigos distantes.
- Ausência de um sistema centralizado de histórico e classificação.

### 1.3. Solução Proposta
Criar uma aplicação mobile que permita:
1. Criar uma conta.
2. Encontrar adversários.
3. Criar salas privadas.
4. Convidar amigos.
5. Participar em partidas online.
6. Acompanhar resultados e estatísticas.
7. Consultar histórico de partidas.
8. Utilizar funcionalidades financeiras autorizadas, numa fase posterior.

### 1.4. Objectivos Estratégicos
- Digitalizar uma experiência de jogo tradicional.
- Criar uma comunidade nacional de jogadores.
- Disponibilizar partidas em qualquer local com acesso à internet.
- Desenvolver uma plataforma segura e escalável.
- Criar um modelo de negócio sustentável.
- Preparar a expansão futura para iOS.

---

## 2. Público-Alvo

### 2.1. Mercado Inicial — Angola
A aplicação deverá considerar:
- Língua portuguesa.
- Valores monetários em Kwanza (`AOA`), quando aplicável.
- Números de telefone angolanos (`+244`).
- Conectividade móvel variável.
- Equipamentos Android de diferentes capacidades (entrada e intermédios).
- Experiência simples para utilizadores com diferentes níveis de literacia digital.

### 2.2. Personas
- **Persona A — Jogador casual:** Pretende jogar com amigos e familiares, sem deslocações.
- **Persona B — Jogador competitivo:** Procura adversários, desafios, vitórias e classificação.
- **Persona C — Organizador de partidas:** Pretende criar salas privadas, definir condições e convidar participantes.
- **Persona D — Administrador:** Responsável por supervisionar contas, partidas, reclamações, segurança e operações.

---

## 3. Funcionalidades do Produto

### 3.1. Autenticação e Perfil
- Registo de utilizadores.
- Autenticação por telefone.
- Verificação por código OTP.
- Recuperação de acesso.
- Nome de utilizador.
- Fotografia de perfil.
- Histórico de actividade.
- Gestão de sessão.
- Bloqueio e denúncia de utilizadores.

### 3.2. Lobby Principal
O ecrã inicial deverá apresentar:
- Jogar agora.
- Criar sala.
- Entrar numa sala.
- Convidar amigos.
- Classificação geral.
- Histórico.
- Perfil.
- Definições.

### 3.3. Salas de Jogo
Cada sala deverá permitir:
- Definição da modalidade: 2 ou 4 jogadores.
- Criação de código único.
- Entrada por convite.
- Visualização dos participantes.
- Estado de disponibilidade (ready).
- Contagem regressiva para início.
- Cancelamento antes do início.
- Recuperação de ligação quando um jogador fica offline.

### 3.4. Matchmaking
O sistema deverá permitir encontrar automaticamente adversários com base em:
- Modalidade pretendida (2 ou 4 jogadores).
- Disponibilidade dos jogadores.
- Tempo de espera.
- Preferência por partidas públicas ou privadas.

### 3.5. Motor do Jogo
Responsabilidades:
- Implementar as regras tradicionais.
- Gerir os turnos.
- Gerar os resultados dos dados.
- Controlar movimentos das peças.
- Validar jogadas.
- Detectar condições de vitória.
- Registar os acontecimentos da partida.
- Sincronizar o estado entre jogadores.

> [!CAUTION]
> **Regra Fundamental:** O servidor será a autoridade final sobre o estado da partida. O cliente mobile **nunca** poderá determinar unilateralmente os resultados dos dados ou validar movimentos. As regras tradicionais exactas deverão ser documentadas e aprovadas pelo Product Owner em [`GAME_RULES.md`](./GAME_RULES.md) antes da implementação definitiva.

### 3.6. Melhorias Digitais
- Convites por link.
- Notificações de turno.
- Chat simples ou mensagens predefinidas (sujeito a decisão `PO-006`).
- Emojis e reacções.
- Reconexão automática.
- Histórico de movimentos.
- Efeitos sonoros.
- Animações.
- Classificação de jogadores.
- Estatísticas de desempenho.

### 3.7. Sistema Financeiro — Fase Condicionada (Desactivado no MVP)
A componente financeira permanecerá **desactivada** até existir validação jurídica e autorização aplicável.

Funcionalidades previstas para estudo posterior (Fase 7):
- Carteira individual, depósitos, levantamentos, saldo disponível e histórico financeiro.
- Criação de partidas com valores monetários, retenção dos valores de entrada (escrow), distribuição dos prémios e comissão da plataforma.
- Reconciliação financeira e gestão de disputas.

**Regra absoluta no protótipo/MVP:** Não deverá existir dinheiro real, cobrança, promessa de prémio monetário ou simulação de levantamento.

---

## 4. Requisitos Funcionais

| ID | Requisito | Prioridade |
| :--- | :--- | :--- |
| **RF01** | Registo de utilizador | Alta |
| **RF02** | Login e autenticação | Alta |
| **RF03** | Gestão de perfil | Alta |
| **RF04** | Criar sala privada | Alta |
| **RF05** | Entrar numa sala | Alta |
| **RF06** | Partidas de 2 jogadores | Alta |
| **RF07** | Partidas de 4 jogadores | Alta |
| **RF08** | Motor de jogo | **Crítica** |
| **RF09** | Sincronização em tempo real | **Crítica** |
| **RF10** | Reconexão automática | Alta |
| **RF11** | Histórico de partidas | Média |
| **RF12** | Classificação | Média |
| **RF13** | Notificações | Média |
| **RF14** | Painel administrativo | Alta |
| **RF15** | Carteira financeira autorizada | Futura (Condicionada) |
| **RF16** | Gestão de apostas autorizadas | Futura (Condicionada) |

---

## 5. Requisitos Não Funcionais

- **Desempenho:** Interfaces rápidas, sincronização eficiente, baixo consumo de dados móveis, suporte a dispositivos Android de entrada e intermédios.
- **Disponibilidade:** Monitorização dos serviços, recuperação de falhas, backups automáticos, registo de erros.
- **Segurança:** Autenticação segura, comunicação cifrada, protecção de dados pessoais, controlo de permissões, protecção contra manipulação de partidas, registo de eventos críticos, protecção contra abuso de APIs.
- **Escalabilidade:** Permitir aumentar progressivamente o número de utilizadores e partidas simultâneas sem reconstruir a plataforma.
- **Integridade:** O servidor controla turnos, valida jogadas, gera dados, atribui identificador único a cada partida, regista acontecimentos relevantes e calcula o resultado final.

---

## 6. Arquitectura Tecnológica Proposta

- **Aplicação mobile:** Flutter / Dart (Android-first, preparação para iOS, código partilhado, boas animações).
- **Backend:** Node.js com NestJS / TypeScript (utilizadores, autenticação, salas, motor de partidas, matchmaking, APIs, tempo real).
- **Comunicação em tempo real:** WebSockets.
- **Base de dados relacional:** PostgreSQL.
- **Cache / Estado efémero / Filas:** Redis.
- **Infraestrutura:** Cloud hosting, Docker, CI/CD, gestão de variáveis de ambiente, monitorização, backups, ambientes separados (`dev`, `staging`, `prod`).
- **Painel administrativo:** Aplicação web para administração e supervisão do sistema.

Ver detalhes em [`ARCHITECTURE.md`](./ARCHITECTURE.md).

---

## 7. Modelo de Dados Inicial

### Entidades Principais (MVP)
`Users`, `UserProfiles`, `GameRooms`, `GamePlayers`, `Games`, `GameMoves`, `GameEvents`, `GameResults`, `MatchmakingQueue`, `Notifications`, `Reports`, `AdminUsers`, `AuditLogs`.

### Entidades Financeiras Futuras (Desenhadas Separadamente — Fase 7)
`Wallets`, `WalletTransactions`, `GameEntries`, `EscrowTransactions`, `Payouts`, `PaymentProviders`, `ReconciliationRecords` — com livro de movimentos imutável e valores armazenados em unidades monetárias inteiras.

Ver especificação detalhada em [`DATABASE_SCHEMA.md`](./DATABASE_SCHEMA.md).

---

## 8. Segurança e Prevenção de Fraudes

O sistema deve mitigar:
1. Manipulação de resultados.
2. Utilização de versões modificadas da aplicação.
3. Tentativas de alterar movimentos.
4. Utilização de múltiplas contas.
5. Abandono intencional de partidas.
6. Perda de conexão.
7. Repetição de pedidos de transacção (replay).
8. Acesso não autorizado a contas.
9. Manipulação de resultados financeiros (Fase 7).
10. Conluio entre jogadores.

Os resultados dos dados devem ser gerados no servidor com aleatoriedade criptograficamente segura e auditável, guardando eventos suficientes para reconstruir qualquer partida em caso de reclamação. Ver [`SECURITY.md`](./SECURITY.md).

---

## 9. Modelo de Negócio

Sujeito a aprovação jurídica. Hipóteses a estudar:
- Comissão sobre partidas autorizadas.
- Funcionalidades premium.
- Personalização de perfis e elementos cosméticos.
- Parcerias comerciais.

Não assumir qualquer percentagem de comissão ou modelo de cobrança antes de estudar custos, legislação e viabilidade financeira.

---

## 10. Plano de Desenvolvimento

- **Fase 0 — Descoberta e validação:** PRD aprovado, regras oficiais documentadas, mapa de funcionalidades, arquitectura aprovada, avaliação jurídica inicial, plano de execução.
- **Fase 1 — Design e prototipagem:** Identidade visual, wireframes, protótipo navegável, Design System, fluxos de utilização.
- **Fase 2 — Fundação técnica:** Repositório Git, estrutura backend, base de dados, aplicação Flutter, autenticação, infra de desenvolvimento.
- **Fase 3 — Motor de jogo:** Regras implementadas, sistema de dados, movimentação, turnos, condições de vitória, testes automatizados.
- **Fase 4 — Multiplayer:** Salas privadas, convites, partidas públicas, matchmaking, sincronização, reconexão.
- **Fase 5 — Administração:** Dashboard, gestão de contas, gestão de partidas, denúncias, logs, indicadores.
- **Fase 6 — Testes e piloto:** Testes funcionais, carga, segurança, diferentes dispositivos Android, piloto com utilizadores, relatório de qualidade.
- **Fase 7 — Componente financeira (condicionada):** Somente após parecer jurídico favorável e autorizações necessárias (integrações, carteira, ledger, escrow, prémios, reconciliação, KYC/AML, jogo responsável).
- **Fase 8 — Lançamento:** Produção, Google Play, política de privacidade, termos de utilização, documentação técnica, plano de suporte, monitorização.

---

## 11. Critérios de Aceitação do MVP

O MVP (sem apostas e sem dinheiro real) só é considerado concluído quando:
- [ ] Utilizador consegue criar conta e iniciar sessão.
- [ ] É possível criar e entrar em salas.
- [ ] 2 jogadores conseguem jogar uma partida completa.
- [ ] 4 jogadores conseguem jogar uma partida completa.
- [ ] Todas as regras aprovadas são respeitadas pelo motor no servidor.
- [ ] Os movimentos são sincronizados em tempo real.
- [ ] Desconexão e reconexão são tratadas correctamente.
- [ ] Resultados são calculados exclusivamente no servidor.
- [ ] Histórico das partidas é persistido.
- [ ] Painel administrativo funciona operacionalmente.
- [ ] Não existem erros críticos conhecidos.
- [ ] Testes de segurança essenciais estão aprovados.

---

## 12. Indicadores de Sucesso (KPIs)

Utilizadores registados; DAU/MAU; partidas iniciadas e concluídas; taxa de abandono; tempo médio por partida; tempo de espera por adversário; taxa de reconexão; erros por partida; reclamações por 1.000 partidas; retenção de utilizadores.

---

## 13. Principais Riscos e Mitigações

| Risco | Mitigação |
| :--- | :--- |
| Regras mal interpretadas | Validação com jogadores experientes e aprovação formal do PO em `GAME_RULES.md` |
| Falhas de sincronização | Autoridade central do servidor + snapshots sequenciados |
| Fraude | Validação server-side, RNG seguro e auditoria de eventos |
| Internet instável | Reconexão automática e recuperação completa de estado |
| Custos cloud elevados | Monitorização, payloads compactos e optimização contínua |
| Falta de autorização legal | Parecer jurídico e licenciamento ISJ antes de qualquer operação financeira |
| Falhas nos pagamentos | Integrações autorizadas e reconciliação (Fase 7) |
| Desenvolvimento inconsistente por IA | Arquitectura, testes obrigatórios, revisão e governação estrita |

---

## 14. Definição de Concluído (Definition of Done)

Ver [`GOVERNANCE.md`](../GOVERNANCE.md#6-definição-de-concluído-definition-of-done--dod).

---

## 15. Questões em Aberto

Ver registo detalhado e acompanhamento de bloqueios em [`DECISIONS.md`](../DECISIONS.md#2-questões-em-aberto-do-product-owner-prd-secção-15) (`PO-001` a `PO-010`).

---

## 16. Resultado Esperado

Entregar uma plataforma Android funcional capaz de suportar partidas online de 2 e 4 jogadores, salas privadas, matchmaking, histórico, classificação e administração, preparada para evolução para iOS e eventual integração financeira legalmente autorizada.
