---
type: Reference
title: Rotas
description: Mapa das URLs em português do app, com o controller e quem pode acessar cada uma.
resource: ../../config/routes.rb
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T23:30:00Z
---

# Visão geral

Os caminhos ficam em português (`path:` e `path_names:` em `config/routes.rb`), mas os nomes das rotas e dos controllers continuam em inglês (`new_job_posting_path` → `/vagas/nova`). A home (`/`) mostra as vagas em seções por categoria; `/vagas` (`job_postings#index`) é a lista com busca e filtros.

# Mapa

| Caminho | Controller#ação | Acesso |
|---|---|---|
| `/` | `home#index` | livre |
| `/categorias/:slug` | `categories#show` | livre |
| `/sessao/entrar`, `POST /sessao`, `DELETE /sessao` | `sessions` | livre (sair exige login) |
| `/cadastro` | `registrations#new/create` | só deslogado |
| `POST /auth/google_oauth2`, `/auth/google_oauth2/callback`, `/auth/failure` | middleware do OmniAuth, `omniauth_callbacks#passthru/create/failure` | livre; com o login com Google desligado o POST responde 404 ([login com Google](login-com-google.md)) |
| `/cadastro/google` | `google_registrations#new/create` | só deslogado, com os dados do Google na sessão |
| `POST`/`DELETE /notificacoes-push` | `push_subscriptions#create/destroy` | logado (401 sem login, sem redirect); JSON do `push.js` ([push](notificacoes.md#assinatura)) |
| `/perfil/google/vincular`, `POST`/`DELETE /perfil/google` | `google_identities#new/create/destroy` | logado; vincular pede a senha atual |
| `/senhas/esqueci`, `/senhas/:token/redefinir` | `passwords` | livre |
| `/confirmar-email`, `POST /confirmar-email/reenviar` | `email_verifications#show/create/resend` | logado |
| `/perfil`, `DELETE /perfil` | `profiles#edit/update/destroy` | logado; excluir a conta pede a senha atual |
| `/termos`, `/privacidade` | `legal#terms/privacy` | livre |
| `/vagas` | `job_postings#index` | livre; busca e filtros por query string (`q`, `category`, `locality_id`, `employment_type`, `work_mode`, `status`), ver [vaga](../dominio/vaga.md#busca-e-filtros) |
| `/vagas/:id-slug` | `job_postings#show` | livre; só o id ou slug velho dá 301 para a URL canônica ([SEO da vaga](../dominio/vaga.md#seo)) |
| `/vagas/nova`, `POST /vagas` | `job_postings#new/create` | perfil completo |
| `/vagas/:id/editar`, `PATCH`/`DELETE /vagas/:id` | `job_postings#edit/update/destroy` | dono |
| `PATCH /vagas/:id/encerrar`, `PATCH /vagas/:id/renovar` | `job_postings#close/renew` | dono |
| `/minhas-vagas` | `my_job_postings#index` | logado |
| `/minhas-candidaturas` | `my_job_applications#index` | logado |
| `POST`/`DELETE /vagas/:id/candidatura` | `job_applications#create/destroy` | logado; criar exige perfil completo |
| `POST /candidaturas/:id/contato?channel=phone\|whatsapp` | `job_application_contacts#create` | dono da vaga (404 para os outros); redireciona para `tel:` ou `wa.me` |
| `GET`/`POST /vagas/:id/denuncia` | `reports#new/create` | logado com e-mail confirmado; não o dono ([denúncia](../dominio/denuncia.md)) |
| `/admin` | `admin/dashboard#show` | admin (404 para os outros) |
| `/admin/vagas`, `/admin/vagas/:id` | `admin/job_postings#index/show/destroy` | admin |
| `POST`/`DELETE /admin/vagas/:id/encerramento` | `admin/job_posting_closures#create/destroy` | admin |
| `/admin/denuncias`, `POST /admin/vagas/:id/denuncias/revisao` | `admin/reports#index`, `admin/report_reviews#create` | admin |
| `/admin/categorias`, `/admin/categorias/nova`, `/admin/categorias/:slug/editar` | `admin/categories` (sem `show`) | admin |
| `/admin/usuarios`, `/admin/usuarios/:id/suspensao` | `admin/users#index`, `admin/suspensions#create/destroy` | admin |
| `/admin/auditoria` | `admin/audit_events#index` ([auditoria](auditoria.md)) | admin |
| `/admin/erros` | engine `SolidErrors::Engine` ([erros](admin.md#erros)) | admin |
| `/up` | `rails/health#show` | health check |
| `/manifest.json`, `/service-worker.js` | `rails/pwa` | [PWA](pwa.md) (público) |

Detalhes por área: [autenticação](autenticacao.md), [login com Google](login-com-google.md), [verificação de e-mail](verificacao-de-email.md), [perfil completo](perfil-completo.md), [LGPD](lgpd.md), [vaga](../dominio/vaga.md), [candidatura](../dominio/candidatura.md) e [admin](admin.md).

As ações disparadas por `button_to` ou pelo modal de exclusão respondem com `redirect_to ..., status: :see_other`: vaga (inclusive encerrar e renovar), candidatura, perfil (inclusive a exclusão da conta), admin e sair. O Turbo envia esses pedidos por fetch e, sem o 303, repetiria o DELETE no destino (ver [componentes de UI](../componentes-ui.md#turbo)). Os formulários de login, cadastro, senha e confirmação de e-mail redirecionam com o status padrão (302).
