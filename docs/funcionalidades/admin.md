---
type: Feature
title: Painel de admin
description: Namespace /admin, invisível (404) para quem não é admin, para listar, buscar e filtrar vagas e contas, remover vagas e suspender ou reativar contas.
resource: ../../app/controllers/admin/base_controller.rb
tags: [abuso]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T20:00:00Z
sources:
  - resource: ../../app/controllers/admin/
  - resource: ../../lib/tasks/admin.rake
---

# Visão geral

Todo controller do painel herda de `Admin::BaseController`, que levanta `RoutingError` (404) para quem não está logado ou não é admin: o painel não se revela. O link "Admin" aparece no menu do usuário só para admins.

# Papel de admin

Não há tela para dar ou tirar o papel. O primeiro admin nasce pela rake task:

```sh
bin/rails "admin:promover[email]"   # admin: true
bin/rails "admin:rebaixar[email]"   # admin: false
```

# Telas

| Rota | O que faz |
|---|---|
| `/admin` e `/admin/vagas` | lista as vagas, mais recentes primeiro e 20 por página ([paginação](../componentes-ui.md)), inclusive as de contas suspensas, com a situação (badge) e o botão de remover; remover volta para a mesma página. Tem a busca e os filtros da lista pública (ver abaixo) |
| `DELETE /admin/vagas/:id` | apaga a [vaga](../dominio/vaga.md) e as candidaturas dela |
| `/admin/usuarios?q=&state=` | lista as contas, mais recentes primeiro e 20 por página (o link de página mantém os parâmetros), com busca por nome ou e-mail (`User.search`) e filtro de estado: `active`, `suspended` ou `admin` (scopes `active`, `suspended`, `admins`; valor fora da lista mostra todas). Cada conta mostra quantas vagas tem, com link para `/admin/vagas?user_id=` |
| `POST /admin/usuarios/:id/suspensao` | suspende a conta |
| `DELETE /admin/usuarios/:id/suspensao` | reativa a conta |

# Busca e filtros de vagas

`/admin/vagas` usa `JobPosting::AdminFilter`, subclasse do `JobPosting::Filter` da [vaga](../dominio/vaga.md#busca-e-filtros) (o mesmo partial `job_postings/_filter_form`), com duas diferenças:

- a situação padrão é `all` (o admin modera também as encerradas e vencidas), via `#default_status`;
- o filtro `user_id` (autor), que chega pelo link da lista de contas. Com ele, a tela mostra "Vagas de Fulano", um link para tirar só o autor, e o form o mantém num campo oculto. Autor inexistente é ignorado.

O escopo base é `JobPosting.all`: aparecem as vagas de contas suspensas.

Suspender e reativar voltam para a página de onde o admin veio (`redirect_back_or_to`), mantendo a busca.

# Efeitos da suspensão

- Bloqueia o login e apaga as sessões abertas (ver [usuário](../dominio/usuario.md#suspensão) e [autenticação](autenticacao.md)).
- Esconde as vagas e as candidaturas da conta (scopes `visible`). As vagas dão 404 para os outros; o admin ainda abre a página e vê o alerta de conta suspensa.
- Não apaga nada: reativar devolve tudo como estava.
- Admin não pode ser suspenso pelo painel: a lista não mostra o botão e o `Admin::SuspensionsController` recusa. A trava está só no controller; `User#suspend!` não confere o papel.

Ainda não há log de ações de admin, fila de denúncias, CRUD de categorias nem encerramento de vaga pelo admin: estão nas etapas seguintes do [plano](../plano.md).
