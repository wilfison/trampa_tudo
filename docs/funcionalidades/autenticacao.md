---
type: Feature
title: Autenticação, cadastro e senha
description: Login por e-mail e senha com sessão em cookie assinado, cadastro próprio, redefinição de senha e troca de e-mail com a senha atual.
resource: ../../app/controllers/concerns/authentication.rb
tags: [conta, seguranca]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-28T18:00:00Z
sources:
  - resource: ../../app/controllers/concerns/authentication.rb
  - resource: ../../app/controllers/sessions_controller.rb
  - resource: ../../app/controllers/registrations_controller.rb
  - resource: ../../app/controllers/passwords_controller.rb
  - resource: ../../app/controllers/profiles_controller.rb
---

# Visão geral

A base é o `bin/rails g authentication` do Rails 8: models `User` e `Session`, `Current.session` / `Current.user` e o concern `Authentication`, incluído no `ApplicationController`. Todo controller exige login, a não ser que declare `allow_unauthenticated_access`. O generator não cria cadastro; o `RegistrationsController` é do projeto.

# Sessão

- Entrar cria um registro em `sessions` (com `user_agent` e `ip_address`) e grava `session_id` num cookie assinado, `httponly` e `same_site: :lax`, que vence em 30 dias (`Session::LIFETIME`).
- **Validade:** a sessão vale 30 dias sem uso, contados do `updated_at`. Cada uso renova o prazo e o cookie, no máximo uma vez por dia (`Session::REFRESH_INTERVAL`), para não gravar no banco a cada pedido. Em production, a tarefa recorrente `clear_expired_sessions` (`config/recurring.yml`) apaga as vencidas todo dia.
- A sessão só é retomada pelo scope `Session.resumable`: dentro do prazo e de [usuário](../dominio/usuario.md) ativo (`User.active`). Suspender a conta derruba o acesso mesmo com cookie válido. O Action Cable usa o mesmo scope.
- Quem não está logado e acessa uma página protegida é mandado para `/sessao/entrar`, e a URL fica guardada para voltar depois do login.
- Login de conta suspensa é recusado com "Esta conta está suspensa.".

# Telas

| Rota | Controller | Observação |
|---|---|---|
| `/sessao/entrar` | `SessionsController#new/create` | login; `DELETE /sessao` sai |
| `/cadastro` | `RegistrationsController` | nome, e-mail, senha, celular (opcional), localidade e aceite dos termos; logado é redirecionado para a home |
| `/senhas/esqueci` | `PasswordsController#new/create` | manda o link de redefinição; a resposta é a mesma exista ou não a conta |
| `/senhas/:token/redefinir` | `PasswordsController#edit/update` | troca a senha e apaga todas as sessões |
| `/perfil` | `ProfilesController` | nome, e-mail, celular, localidade e bio; a conta do Google; no fim, excluir a conta |
| `/cadastro/google`, `/perfil/google` | `GoogleRegistrationsController`, `GoogleIdentitiesController` | ver [login com Google](login-com-google.md) |

Depois do cadastro, o app já loga a pessoa, manda o código de [verificação de e-mail](verificacao-de-email.md) e abre a tela de confirmação.

Login e cadastro também têm o botão do Google, quando ligado: ver [login com Google](login-com-google.md).

# Conta sem senha

A conta criada pelo [Google](login-com-google.md) não tem senha: `users.password_digest` aceita nulo e o `User` usa `has_secure_password validations: false`, com as validações refeitas no model (mínimo de 8, confirmação, limite de 72 bytes do bcrypt e "não apaga a senha de quem tem"). A senha é obrigatória ao criar a conta (contextos `:create` e `:registration`), a não ser que ela já nasça com a `Identity` do Google.

- `User#password_set?` diz se há senha. Login por senha em conta sem senha recebe a mesma mensagem genérica, e `authenticate_password` roda um bcrypt de mentira para o tempo da resposta não revelar quais contas não têm senha.
- Sem senha, a conta não troca o e-mail (o campo fica só leitura) nem é excluída. O perfil mostra o aviso com "Definir senha": um `POST /senhas` sem e-mail, que, logado, manda o link de redefinição para o e-mail da própria conta e volta ao perfil. O link de sempre serve, porque o token só depende do e-mail quando não há salt.

# Decisões e armadilhas

- **Senha em branco na redefinição** é recusada à mão: o `has_secure_password` ignora senha vazia num update, e o update "daria certo" sem trocar nada.
- **Trocar o e-mail pede a senha atual**: sem isso, uma sessão roubada trocaria o e-mail e depois redefiniria a senha. Ao trocar, o app avisa o endereço antigo (`EmailVerificationMailer.email_changed`), encerra as outras sessões, zera a verificação e manda um código para o novo endereço.
- **Login, redefinição de senha, troca de e-mail, exclusão da conta e vínculo com o Google** gravam um evento na [trilha de auditoria](auditoria.md), com data e IP, para investigar acesso indevido.
- **Excluir a conta também pede a senha atual**, pelo mesmo motivo; detalhes em [LGPD](lgpd.md#exclusão-da-conta).
- O link de redefinição expira no prazo padrão do Rails e deixa de valer se o e-mail mudar (ver [usuário](../dominio/usuario.md#token-de-redefinição-de-senha)).
- **E-mail duplicado em corrida** (dois cadastros simultâneos, ou troca de e-mail no perfil): o índice único levanta `RecordNotUnique`, tratado como erro de validação `:taken`.
- O perfil edita uma instância própria do usuário (`User.find`), para um update inválido não alterar o `Current.user` mostrado no cabeçalho.
- **Campo-isca no cadastro** (gem `invisible_captcha`): o formulário leva um campo `subtitle` dentro de um `.d-none`, que só robô preenche. O CSS inline da gem fica desligado (`visual_honeypots: true`): ele sorteia estratégias que deixam o campo ao alcance de extensões que preenchem formulário, e pediria nonce da CSP. Preenchido, o cadastro devolve o formulário com o que foi digitado e uma mensagem genérica (status 422), sem criar a conta. As checagens de tempo e de spinner da gem ficam desligadas (`config/initializers/invisible_captcha.rb`): guardam estado na sessão e barram quem abre o formulário em duas abas.
- Login, cadastro, "esqueci a senha", a atualização do perfil e a exclusão da conta têm [limites de uso](limites-de-uso.md).
- **O cadastro salva com `context: :registration`**, que pula as validações `on: :create`: validação que precisa valer no cadastro declara os dois contextos.
