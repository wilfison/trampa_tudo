---
type: Model
title: Usuário (User)
description: Conta única que publica vagas e se candidata; guarda celular em E.164, verificação de e-mail, papel de admin e suspensão.
resource: ../../app/models/user.rb
tags: [conta, perfil, seguranca]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T23:30:00Z
sources:
  - resource: ../../app/models/user.rb
  - resource: ../../app/models/user/email_verification.rb
  - resource: ../../app/models/identity.rb
  - resource: ../../app/helpers/phones_helper.rb
  - resource: ../../db/schema.rb
---

# Visão geral

Há um só tipo de conta: qualquer usuário publica [vagas](vaga.md) e se [candidata](candidatura.md) às dos outros. Para fazer as duas coisas o perfil precisa estar completo, ou seja, `profile_complete?`: e-mail confirmado **e** celular preenchido (ver [perfil completo](../funcionalidades/perfil-completo.md)).

A autenticação vem do generator do Rails 8 (`has_secure_password`, model `Session`), com cadastro próprio (ver [autenticação](../funcionalidades/autenticacao.md)) e [login com Google](../funcionalidades/login-com-google.md).

# Schema

| Coluna | Tipo | Regra |
|---|---|---|
| `name` | string | obrigatório, até 100, `squish` |
| `email_address` | string | obrigatório, único (índice), formato de e-mail, normalizado com `strip.downcase` |
| `password_digest` | string | senha com no mínimo 8 caracteres (`PASSWORD_MIN_LENGTH`) e até 72 bytes; nulo na conta criada pelo Google (ver [conta sem senha](../funcionalidades/autenticacao.md#conta-sem-senha)) |
| `phone` | string | opcional; celular brasileiro em E.164 |
| `locality_id` | bigint | [localidade](localizacao.md), obrigatória |
| `bio` | text | opcional, até 280 (`BIO_MAX_LENGTH`); vazio vira `nil` |
| `email_verified_at` e `email_verification_*` | | estado da [verificação de e-mail](../funcionalidades/verificacao-de-email.md) |
| `admin` | boolean | padrão `false`; dado só por rake task (ver [admin](../funcionalidades/admin.md)) |
| `suspended_at` | datetime | preenchido quando a conta está suspensa |
| `terms_accepted_at` | datetime | quando aceitou os termos no cadastro; nulo nas contas criadas por fora do cadastro (ver [LGPD](../funcionalidades/lgpd.md)) |

Associações: `has_many :sessions`, `:identities`, `:job_postings` e `:job_applications`, todas com `dependent: :destroy`. É essa cascata que a [exclusão da conta](../funcionalidades/lgpd.md#exclusão-da-conta) usa. `has_many :push_subscriptions` (`dependent: :delete_all`) guarda as assinaturas de push de cada navegador, presas à sessão de login ([push](../funcionalidades/notificacoes.md#assinatura)).

`notifiable?` (conta ativa e e-mail confirmado) decide se a pessoa recebe os avisos por e-mail ([notificações](../funcionalidades/notificacoes.md)).

O atributo virtual `terms_of_service` (boolean) só é validado nos contextos `:registration` e `:google_registration`.

# Identidades externas

`Identity` (tabela `identities`: `user_id`, `provider`, `uid`) liga a conta a um provedor de login; por enquanto só o Google (`Identity::GOOGLE`, `"google_oauth2"`). Índices únicos em `(provider, uid)` e em `(user_id, provider)`: um `uid` vale para uma conta só, e cada conta tem no máximo um Google. Não guarda token.

- `google_identity`: o vínculo com o Google ou `nil`.
- `link_google_account(google_account)`: cria o vínculo e grava `identity.link`; devolve `false` se o `uid` ou a conta já foram vinculados no meio do caminho. Com o mesmo e-mail, marca o e-mail como confirmado (`mark_email_verified!`).
- `can_unlink_identity?`: só com o Google vinculado e senha, porque sem senha o Google é a única forma de entrar.

Os fluxos estão em [login com Google](../funcionalidades/login-com-google.md).

# Celular

`User.normalize_phone` deixa só dígitos e põe `+55` na frente; aceita o número com ou sem o 55 do país (12 ou 13 dígitos começando com 55), e vazio vira `nil`. A validação usa `MOBILE_PHONE_FORMAT` (`/\A\+55[1-9]{2}9\d{8}\z/`: DDD sem zero, 9 e oito dígitos). Não há gem de telefone nem verificação por SMS.

Na tela, `PhonesHelper#format_phone` mostra `(93) 99123-4567`; o campo do formulário reexibe o texto digitado quando a validação falha (`phone_field_value`).

# Suspensão

- `suspend!` grava `suspended_at` e apaga todas as sessões, numa transação.
- `reactivate!` limpa `suspended_at`.
- O scope `active` (`suspended_at IS NULL`) é a base dos scopes `visible` de [vaga](vaga.md) e [candidatura](candidatura.md), e a sessão por cookie só é retomada para usuário ativo.

# Token de redefinição de senha

O `generates_token_for :password_reset` inclui o `email_address`, além do trecho do salt da senha. Assim, trocar o e-mail invalida um link de redefinição já enviado ao endereço antigo.

# Outros scopes

- `recent`: `created_at` decrescente.
- `search(term)`: `ILIKE` em nome ou e-mail, com o termo escapado por `sanitize_sql_like`; usado na lista de usuários do admin.
- `suspended` e `admins`: filtro de estado da lista de usuários do [admin](../funcionalidades/admin.md).
