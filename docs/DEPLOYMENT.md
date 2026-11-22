# Infraestrutura, Ambientes e Deployment — Não Te Errites

| Campo | Valor |
| :--- | :--- |
| **Versão** | 0.1.0 (Rascunho Fase 0) |
| **Responsável** | Agente 08 (DevOps) + Agente 01 (Arquitectura) |
| **Princípio** | Ambientes isolados (`dev`, `staging`, `production`), segredos fora do código, backups e monitorização desde o lançamento |

---

## 1. Separação de Ambientes

| Ambiente | Finalidade | Base de Dados / Redis | Deploy |
| :--- | :--- | :--- | :--- |
| **`development`** | Desenvolvimento local (Docker Compose) e integração contínua | Containers locais efémeros (OTP em modo log local apenas em `dev`) | Local / Automático em branch de desenvolvimento |
| **`staging`** | Validação de QA, testes em dispositivos Android reais e piloto controlado | Instâncias cloud dedicadas e isoladas | Automático após merge em `main` com testes verdes |
| **`production`** | Operação pública em Angola (Google Play) | PostgreSQL gerido (com PITR/backups) + Redis gerido + TLS/WSS | Promoção manual após aprovação de QA + Product Owner |

> [!CAUTION]
> **Regra de Segredos:** Credenciais de `staging` e `production` nunca são partilhadas entre si e nunca entram em Git. Cada ambiente utiliza o seu próprio cofre de segredos e ficheiros `.env.example` apenas com chaves vazias documentadas.

---

## 2. Containerização e Execução Local (`infra/`)

Na Fase 2 será criado um `infra/docker-compose.yml` com:
- `postgres` (PostgreSQL 16)
- `redis` (Redis 7)
- `backend` (build multi-stage Node 22 + NestJS)
- `admin` (Fase 5 — build estático/SSR do painel administrativo)

---

## 3. Pipeline CI/CD (GitHub Actions)

### Em cada Pull Request:
1. **Lint & Typecheck:** Backend (ESLint + `tsc --noEmit`), Mobile (`flutter analyze`, `dart format --output=none --set-exit-if-changed`).
2. **Testes Automatizados:** Unitários do Game Engine, integração Backend (com serviços Postgres/Redis) e `flutter test`.
3. **Segurança:** Scan de segredos, verificação de dependências críticas e validação de que nenhum módulo financeiro foi activado indevidamente no MVP.
4. **Build Verification:** Compilação Docker do backend e `flutter build apk --debug` (ou `--release` em tags).

### Em Releases / Produção:
1. Build assinado de **Android App Bundle (`.aab`)** com keystore gerido fora do repositório.
2. Execução segura de migrações PostgreSQL (com backup prévio verificado).
3. Deploy com zero-downtime / drenagem controlada de ligações WebSocket.
4. Smoke tests pós-deploy (healthcheck REST, handshake WS, conectividade DB/Redis).

---

## 4. Disponibilidade, Backups e Observabilidade

- **Healthchecks:** `/health/live` (processo activo) e `/health/ready` (PostgreSQL + Redis acessíveis).
- **Backups PostgreSQL:** Snapshots diários automáticos + Point-in-Time Recovery (PITR), retenção mínima de 30 dias e testes periódicos de restauro em ambiente isolado.
- **Logs Estruturados:** JSON com `traceId`, `gameId` e nível de severidade — com redacção automática de telefones, OTPs e tokens.
- **Métricas & Alertas:** Latência REST/WS, salas activas, taxa de reconexão, taxa de erros 5xx, uso de CPU/RAM, falhas no gateway SMS e erros do motor de jogo.

---

## 5. Checklist de Publicação na Google Play (Fase 8 — MVP Sem Dinheiro Real)

- [ ] Entidade publicadora definida (`PO-009`) e conta Google Play Console verificada.
- [ ] Build `.aab` assinada via Play App Signing, ofuscada e testada na faixa de testes internos/fechados.
- [ ] Política de Privacidade e Termos de Utilização publicados em português (alinhados à legislação angolana).
- [ ] Formulário *Data Safety* da Google Play preenchido com rigor (telefone para autenticação, foto de perfil opcional, dados de diagnóstico).
- [ ] Classificação etária e declaração explícita de **ausência de jogos de azar / apostas com dinheiro real** no MVP.
- [ ] Canal de suporte ao utilizador e procedimento de resposta a incidentes activos.
