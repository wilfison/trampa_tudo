# Update Log

## 2026-11-25
* **Update**: paginação com `pagy` (20 por página) — [componentes de UI](/componentes-ui.md) (`ui.pagination`), [frontend](/infraestrutura/frontend.md), [categoria](/dominio/categoria.md), [vaga](/dominio/vaga.md), [candidatura](/dominio/candidatura.md), [admin](/funcionalidades/admin.md); [plano](/plano.md) marca a paginação.
* **Creation**: [categoria](/dominio/categoria.md) — seções de vagas, home agrupada por categoria e página `/categorias/:slug`.
* **Update**: [vaga](/dominio/vaga.md) (`category_id` obrigatório, listas), [rotas](/funcionalidades/rotas.md), índice do domínio; [plano](/plano.md) marca as categorias da etapa 4.
* **Update**: [candidatura](/dominio/candidatura.md) ganhou o contato do dono com o candidato ("Ligar" e "WhatsApp", contador de tentativas); [rotas](/funcionalidades/rotas.md), [limites de uso](/funcionalidades/limites-de-uso.md) e [componentes de UI](/componentes-ui.md) (`turbo: false` no `ui.button`); [plano](/plano.md) fecha a etapa 3.

## 2026-11-24
* **Update**: [vaga](/dominio/vaga.md) ganhou prazo (`deadline_on`), encerramento (`closed_at`), scope `open`, renovação e "Minhas vagas"; [candidatura](/dominio/candidatura.md) só em vaga aberta e "Minhas candidaturas"; [rotas](/funcionalidades/rotas.md) novas; [plano](/plano.md) marca o ciclo de vida da etapa 3.
* **Creation**: [LGPD básica](/funcionalidades/lgpd.md) — termos de uso, política de privacidade, aceite no cadastro e exclusão da conta.
* **Update**: [rotas](/funcionalidades/rotas.md), [autenticação](/funcionalidades/autenticacao.md), [limites de uso](/funcionalidades/limites-de-uso.md), [usuário](/dominio/usuario.md) e [vaga](/dominio/vaga.md) (`dependent: :delete_all` nas candidaturas); [plano](/plano.md) marca a LGPD básica, fechando a etapa 2.
* **Update**: conferência contra o código corrigiu imprecisões em [rotas](/funcionalidades/rotas.md) (quais ações usam 303), [vaga](/dominio/vaga.md) (botões da página), [admin](/funcionalidades/admin.md) (trava de suspensão só no controller), [configuração](/infraestrutura/configuracao.md), [e-mail](/infraestrutura/e-mail.md), [frontend](/infraestrutura/frontend.md), [verificação de e-mail](/funcionalidades/verificacao-de-email.md), [dev-browser](/desenvolvimento/dev-browser.md) e [qualidade](/desenvolvimento/qualidade.md).
* **Update**: a seção do hook do Claude Code saiu de [qualidade](/desenvolvimento/qualidade.md); o conceito cobre só linters, CI e os git hooks do Overcommit.
* **Creation**: bundle OKF da documentação do projeto, cobrindo o que existe ao fim da etapa 2 parcial (MVP, verificação de e-mail, gate de perfil, limites de uso e admin mínimo) — [index](/index.md).
* **Creation**: domínio — [localização](/dominio/localizacao.md), [usuário](/dominio/usuario.md), [vaga](/dominio/vaga.md), [candidatura](/dominio/candidatura.md).
* **Creation**: funcionalidades — [rotas](/funcionalidades/rotas.md), [autenticação](/funcionalidades/autenticacao.md), [verificação de e-mail](/funcionalidades/verificacao-de-email.md), [perfil completo](/funcionalidades/perfil-completo.md), [limites de uso](/funcionalidades/limites-de-uso.md), [admin](/funcionalidades/admin.md).
* **Creation**: infraestrutura e desenvolvimento — [configuração](/infraestrutura/configuracao.md), [banco](/infraestrutura/banco-de-dados.md), [e-mail](/infraestrutura/e-mail.md), [frontend](/infraestrutura/frontend.md), [deploy](/infraestrutura/deploy.md), [ambiente local](/desenvolvimento/ambiente-local.md), [dev-browser](/desenvolvimento/dev-browser.md), [testes](/desenvolvimento/testes.md), [qualidade](/desenvolvimento/qualidade.md).
* **Update**: [plano](/plano.md) e [componentes de UI](/componentes-ui.md) ganharam frontmatter, com o corpo intacto.
