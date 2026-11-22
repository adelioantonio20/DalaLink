# Enquadramento Legal e Regulatório em Angola — Não Te Errites

| Campo | Valor |
| :--- | :--- |
| **Jurisdição** | República de Angola |
| **Impacto Directo** | Bloqueio obrigatório da Fase 7 (Componente Financeira / Apostas P2P) |
| **Decisões relacionadas** | `ADR-005`, `PO-009`, `PO-010` em [`DECISIONS.md`](../DECISIONS.md) |

> [!WARNING]
> **Nota de Natureza Documental:** Este documento serve exclusivamente para governação de produto e engenharia; **não constitui aconselhamento jurídico**. Todas as decisões legais e regulatórias devem ser validadas por um advogado especializado em Angola e pelas autoridades competentes.

---

## 1. Referências Regulatórias Identificadas (Angola)

Conforme levantado na definição inicial do projecto:
1. **Lei n.º 17/24, de 28 de Outubro (Regime Jurídico dos Jogos):**
   - **Artigo 69.º:** Estabelece o regime de licenciamento para a exploração de jogos e apostas online, incluindo requisitos específicos relativos à entidade exploradora.
   - **Artigo 83.º:** Trata da aprovação/homologação dos sistemas técnicos utilizados na exploração de jogos.
2. **Regulamentação Complementar de 2026:**
   - Inclui o **Instrutivo n.º 2/26** sobre procedimentos no sector dos jogos.
3. **Entidade Supervisora:**
   - **Instituto de Supervisão de Jogos (ISJ)** — entidade relevante para esclarecimento de enquadramento, licenciamento e aprovação técnica da eventual modalidade com valores monetários.

---

## 2. Estratégia de Conformidade por Fases

### Fases 0 a 6 e 8 (MVP — Jogo Social/Recreativo Sem Dinheiro Real)
- **Permitido:** Registo de conta, partidas gratuitas de 2 e 4 jogadores, salas privadas, matchmaking, histórico, classificação, estatísticas e moderação administrativa.
- **Estritamente Proibido:**
  - Qualquer depósito, levantamento, saldo em Kwanza (`AOA`) ou moeda virtual convertível em dinheiro.
  - Qualquer cobrança de entrada em partidas ou distribuição de prémios monetários.
  - **Qualquer simulação de carteira, apostas ou levantamentos** na interface ou no backend do protótipo/MVP.

### Fase 7 (Componente Financeira — Condicionada e Bloqueada)
A Fase 7 **não pode ser iniciada** (nem em código, nem em migrações de base de dados, nem em ecrãs mobile) até estarem cumpridos e arquivados todos os **Gates Obrigatórios** abaixo:

1. **Gate Legal 1 — Parecer Jurídico Formal:** Parecer escrito de advogado especializado em Angola classificando o modelo P2P do *Não Te Errites* à luz da Lei n.º 17/24 e do Instrutivo n.º 2/26.
2. **Gate Legal 2 — Esclarecimento / Licenciamento junto do ISJ:** Confirmação formal dos requisitos aplicáveis à entidade exploradora (`PO-009`), capital/garantias e obtenção da licença aplicável antes de operar com dinheiro real.
3. **Gate Legal 3 — Homologação do Sistema Técnico (Art. 83.º):** Validação dos requisitos de certificação do RNG, auditoria de partidas, retenção de logs e integridade técnica exigidos pelo regulador.
4. **Gate Operacional e Financeiro:** Integração apenas com prestadores de serviços de pagamento autorizados em Angola, implementação de livro razão imutável (partidas dobradas em unidades inteiras), reconciliação financeira, controlos **KYC/AML** (prevenção de branqueamento de capitais) e mecanismos de **jogo responsável** (limites de depósito, auto-exclusão, verificação de maioridade).

---

## 3. Protecção de Dados e Termos no MVP

Mesmo no MVP sem dinheiro real, o lançamento em Angola requer:
- Política de Privacidade clara em língua portuguesa (tratamento do número de telefone, dados de perfil e histórico de partidas em conformidade com o quadro legal angolano de protecção de dados pessoais).
- Termos de Utilização definindo regras de conduta, propriedade intelectual, suspensão de contas abusivas e ausência de prémios monetários no MVP.
