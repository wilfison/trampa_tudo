---
type: Feature
title: Login com Google
description: Entrar, criar conta e vincular a conta do Google pelo OmniAuth; a conta é reconhecida pelo uid, nunca pelo e-mail, e vincular a uma conta existente sempre pede a senha dela.
resource: ../../app/controllers/omniauth_callbacks_controller.rb
tags: [conta, seguranca]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-28T18:00:00Z
sources:
  - resource: ../../config/initializers/omniauth.rb
  - resource: ../../app/controllers/omniauth_callbacks_controller.rb
  - resource: ../../app/controllers/google_registrations_controller.rb
  - resource: ../../app/controllers/google_identities_controller.rb
  - resource: ../../app/models/google_account.rb
  - resource: ../../app/models/identity.rb
---

# Visão geral

"Entrar com Google" usa as gems `omniauth-google-oauth2` e `omniauth-rails_csrf_protection`. O app só usa o Google para entrar: pede os escopos `email,profile`, não guarda token e não chama a API do Google. O vínculo fica no model `Identity` (ver [usuário](../dominio/usuario.md#identidades-externas)).

O fluxo começa num `POST /auth/google_oauth2` com o token CSRF (o OmniAuth 2 recusa GET), atendido pelo middleware do OmniAuth, que redireciona ao Google. A volta cai em `GET /auth/google_oauth2/callback` (`OmniauthCallbacksController#create`); falhas (cancelar no Google, `state` inválido) caem em `/auth/failure`.

`GoogleAccount.from_auth` confere o retorno: só aceita `info.email` preenchido com `info.email_verified` verdadeiro. A gem só preenche `info.email` com o e-mail que o Google confirmou (o outro fica em `info.unverified_email`, que o app nunca usa).

# Ligado ou desligado

`config/initializers/omniauth.rb` define `GoogleLogin.enabled`:

- **Ligado** com `TT_GOOGLE_CLIENT_ID` e `TT_GOOGLE_CLIENT_SECRET` (ver [configuração](../infraestrutura/configuracao.md)), em test, ou em development com `TT_GOOGLE_MOCK`.
- **Desligado** fora disso: o provider nem é registrado, os botões somem (helper `google_login_enabled?`) e o `POST /auth/google_oauth2` cai na rota do app (`omniauth_callbacks#passthru`), que responde 404.
- Em test e com `TT_GOOGLE_MOCK` o OmniAuth roda em modo de teste (`OmniAuth.config.test_mode`) e **nunca fala com o Google**: o POST redireciona direto ao callback com a conta de `mock_auth`. Ver [dev-browser](../desenvolvimento/dev-browser.md#login-com-google) e [testes](../desenvolvimento/testes.md#helpers).

# A volta do Google

Deslogado:

| Situação | O que acontece |
|---|---|
| `uid` já vinculado | entra na conta vinculada (conta suspensa não entra); nome e e-mail da conta não mudam |
| `uid` novo, e-mail sem conta | guarda os dados pendentes e abre "Concluir cadastro" (`/cadastro/google`) |
| `uid` novo, e-mail de conta existente | não entra nem vincula: guarda os dados pendentes e manda ao login com o e-mail preenchido; entrar com a senha daquela conta vincula o Google |
| `uid` novo, e-mail de conta que já tem outro Google | avisa e não guarda nada |

Logado, a volta é o vínculo pedido no perfil e **nunca troca a conta logada**: `uid` já vinculado só avisa; conta que já tem outro Google, ou conta do Google com o e-mail de outra conta do app, é recusada; senão abre a confirmação de senha em `/perfil/google/vincular`.

# Dados pendentes

O que voltou do Google e ainda não virou conta nem vínculo (`uid`, e-mail, nome e horário) fica só na sessão do Rails, em `session[:pending_google_account]` (cookie cifrado), nunca num campo de formulário. Vale 15 minutos (`GoogleAccount::PENDING_EXPIRES_IN`) e sai em todo login (`start_new_session_for`), ao sair e em qualquer GET fora do fluxo (`discard_pending_google_account_outside_flow`, no concern `Authentication`, antes do `require_authentication`, para valer também nas páginas que exigem login; o fluxo é login, senha esquecida, conclusão do cadastro, vínculo pelo perfil e textos legais): num computador compartilhado, não sobra para a próxima pessoa. O prefetch do Turbo (cabeçalho `X-Sec-Purpose: prefetch`, ao passar o mouse num link) não conta como sair.

# Criar a conta

`GoogleRegistrationsController` mostra o e-mail do Google (só leitura), o nome preenchido, a localidade, o celular opcional e o aceite dos termos, sem senha. A conta nasce ao enviar, na mesma transação que a `Identity`, com `email_verified_at` e `terms_accepted_at` preenchidos e salva no contexto `:google_registration`. E-mail e `uid` vêm da sessão; o formulário não os envia. Não há código de e-mail. Sem celular, o [gate de perfil completo](perfil-completo.md) leva direto ao perfil.

# Vincular e desvincular

- **Pelo login com senha** (`SessionsController#create`): se os dados pendentes têm o mesmo e-mail da conta que entrou, `User#link_google_account` cria a `Identity` antes da sessão; entrar em outra conta não vincula. Quem não lembra a senha redefine e vincula depois pelo perfil: os dados pendentes vencem em 15 minutos e não acompanham o link do e-mail, que pode abrir em outro navegador.
- **Pelo perfil** (`GoogleIdentitiesController`): vincular pede a senha atual, porque uma sessão roubada ligaria o Google de quem a roubou e manteria o acesso. Aceita conta do Google com e-mail diferente do da conta (o e-mail da conta não muda).
- Vincular com o mesmo e-mail marca o e-mail da conta como confirmado, se ainda não estava.
- **Desvincular** (`DELETE /perfil/google`) não pede senha, mas só vale para conta com senha (`can_unlink_identity?`), conferido na tela e no servidor: sem senha, o Google é a única forma de entrar.
- Vincular e desvincular gravam `identity.link` e `identity.unlink` na [trilha de auditoria](auditoria.md).

# Conta sem senha

A conta criada pelo Google não tem senha (`password_set?` falso). Ela não troca o e-mail nem exclui a conta: o perfil mostra o aviso com "Definir senha", que manda o link de redefinição de sempre para o e-mail da própria conta (ver [autenticação](autenticacao.md#conta-sem-senha)).

# Armadilhas

- **Host do retorno**: o OmniAuth monta a `redirect_uri` com o `Host` do pedido, que o cliente pode forjar. Em production o initializer fixa `OmniAuth.config.full_host` em `https://` + `TT_APP_HOST`; em development, `allowed_hosts` só aceita `localhost` e `127.0.0.1` (outro host falha com `invalid_host`, registrado no log).
- O OmniAuth levanta a exceção em development em vez de mandar a `/auth/failure`; o initializer zera `failure_raise_out_environments`.
- Os botões do Google são forms próprios (`ui.button` com `method: :post` e `turbo: false`, partial `shared/_google_button`), fora dos `form_with` de login, cadastro e perfil: o Turbo não segue o redirect para outro domínio, e form aninhado é HTML inválido.
- A CSP não define `form-action` (ver [frontend](../infraestrutura/frontend.md#content-security-policy)), então o POST que redireciona ao Google não é bloqueado.
- O callback, a conclusão do cadastro e a confirmação de senha do vínculo têm [limites de uso](limites-de-uso.md).
- **Desligar o login com Google** (credenciais removidas) deixa as contas criadas por ele sem botão para entrar: o caminho delas passa a ser o "Esqueci minha senha" do login.
- Para pôr no ar, ver [deploy](../infraestrutura/deploy.md#login-com-google).
