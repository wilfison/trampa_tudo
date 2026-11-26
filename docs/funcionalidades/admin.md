---
type: Feature
title: Painel de admin
description: Namespace /admin, invisível (404) para quem não é admin, para listar, buscar e filtrar vagas e contas, encerrar, reabrir e remover vagas, gerenciar categorias e tratar a fila de denúncias e suspender ou reativar contas.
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
| `POST`/`DELETE /admin/vagas/:id/encerramento` | encerra ou reabre a vaga ([abaixo](#encerrar-vaga)) |
| `/admin/denuncias?tab=` | fila de [denúncias](#denúncias): pendentes (padrão) ou `revisadas` |
| `POST /admin/vagas/:id/denuncias/revisao?outcome=` | resolve ou descarta as denúncias pendentes da vaga |
| `/admin/categorias` (`admin/categories`, sem `show`; `nova`, `:slug/editar`) | lista, cria, edita e remove [categorias](#categorias) |
| `/admin/usuarios?q=&state=` | lista as contas, mais recentes primeiro e 20 por página (o link de página mantém os parâmetros), com busca por nome ou e-mail (`User.search`) e filtro de estado: `active`, `suspended` ou `admin` (scopes `active`, `suspended`, `admins`; valor fora da lista mostra todas). Cada conta mostra quantas vagas tem, com link para `/admin/vagas?user_id=` |
| `POST /admin/usuarios/:id/suspensao` | suspende a conta |
| `DELETE /admin/usuarios/:id/suspensao` | reativa a conta |

# Busca e filtros de vagas

`/admin/vagas` usa `JobPosting::AdminFilter`, subclasse do `JobPosting::Filter` da [vaga](../dominio/vaga.md#busca-e-filtros) (o mesmo partial `job_postings/_filter_form`), com duas diferenças:

- a situação padrão é `all` (o admin modera também as encerradas e vencidas), via `#default_status`;
- o filtro `user_id` (autor), que chega pelo link da lista de contas. Com ele, a tela mostra "Vagas de Fulano", um link para tirar só o autor, e o form o mantém num campo oculto. Autor inexistente é ignorado.

O escopo base é `JobPosting.all`: aparecem as vagas de contas suspensas.

Suspender e reativar voltam para a página de onde o admin veio (`redirect_back_or_to`), mantendo a busca.

# Encerrar vaga

`Admin::JobPostingClosuresController` (`/admin/vagas/:id/encerramento`) é a moderação branda: a vaga sai das listas e não recebe candidaturas, mas o histórico fica (remover apaga as candidaturas).

- `POST` chama `close!(by_admin: true)`. Vale também para vaga vencida ou já encerrada pelo dono, que passa a ser da moderação.
- `DELETE` chama `reopen!`, só quando `closed_by_admin?`; senão, alert. O prazo não muda.
- A vaga sai de `JobPosting.visible`: some das listas públicas (inclusive `/vagas?status=all`) e dá 404 para quem não é dono nem admin.
- O dono não reabre nem edita: "Renovar prazo" e "Editar" somem, e `renew`, `edit` e `update` recusam (ver [vaga](../dominio/vaga.md#prazo-e-estado)).
- O botão "Encerrar"/"Reabrir" (`admin_job_posting_closure_button`, em `AdminHelper`) aparece na lista `/admin/vagas` e na página da vaga, para o admin (o admin dono vê o "Reabrir" na própria vaga moderada). Os dois voltam para a página de onde o admin veio.

# Denúncias

A fila de [denúncias](../dominio/denuncia.md) fica em `Admin::ReportsController`. A aba "Denúncias" da navegação mostra um badge com o número de vagas com denúncia pendente. A fila e o badge usam `Report.queued`, que deixa de fora as denúncias de contas suspensas.

- **Pendentes:**
  - uma linha por vaga, as mais denunciadas primeiro e, no empate, a denunciada há mais tempo. A consulta agrupa (`group(:id)` com `COUNT` e `MIN(created_at)`), então o total do `pagy` vem à parte (`count:`);
  - cada linha mostra a situação da vaga, o autor (link para as vagas dele no admin), as denúncias (motivo, detalhe, quem e quando) e as ações:
    - "Resolver" (a denúncia procede) e "Descartar" (sem procedência), que valem para todas as pendentes da vaga (`Admin::ReportReviewsController`, `Report.review!`). O botão leva o `until_id` da denúncia mais nova da linha, e a que chegar depois fica pendente;
    - "Encerrar"/"Reabrir", "Suspender autor"/"Reativar autor" e "Remover vaga", os mesmos botões das outras telas (`AdminHelper`).
- **Revisadas:** uma linha por denúncia, as revisadas há menos tempo primeiro, com o badge Resolvida ou Descartada.
- Agir não resolve sozinho: depois de encerrar ou suspender, o admin clica em "Resolver". Remover a vaga apaga as denúncias dela, e ela some da fila.

# Categorias

`Admin::CategoriesController` é o CRUD de [categoria](../dominio/categoria.md), achada pelo slug (`find_by!(slug:)`).

- A lista segue `Category.ordered` (a ordem da home) e mostra posição, URL e quantas vagas cada uma tem (todas, inclusive encerradas), com link para `/admin/vagas?category=slug`.
- O form tem nome, slug (em branco, sai do nome; mudar quebra os links antigos de `/categorias/:slug` e `/vagas?category=`) e posição.
- Remover só aparece para categoria sem vaga. A trava real é o `restrict_with_error`: com vaga, o `destroy` volta com alert.

# Efeitos da suspensão

- Bloqueia o login e apaga as sessões abertas (ver [usuário](../dominio/usuario.md#suspensão) e [autenticação](autenticacao.md)).
- Esconde as vagas e as candidaturas da conta (scopes `visible`). As vagas dão 404 para os outros; o admin ainda abre a página e vê o alerta de conta suspensa.
- Não apaga nada: reativar devolve tudo como estava.
- Admin não pode ser suspenso pelo painel: a lista não mostra o botão e o `Admin::SuspensionsController` recusa. A trava está só no controller; `User#suspend!` não confere o papel.

Ainda não há log de ações de admin: estão nas etapas seguintes do [plano](../plano.md).
