---
type: Feature
title: Gate de perfil completo (RequiresCompleteProfile)
description: Exige e-mail confirmado e celular para publicar vaga e se candidatar, leva ao passo que falta e volta à página original.
resource: ../../app/controllers/concerns/requires_complete_profile.rb
tags: [perfil, abuso]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-28T18:00:00Z
sources:
  - resource: ../../app/controllers/concerns/requires_complete_profile.rb
  - resource: ../../app/views/layouts/application.html.haml
---

# Visão geral

Ler vagas é livre. **Publicar vaga e se candidatar** exigem `User#profile_complete?`: [e-mail confirmado](verificacao-de-email.md) e celular preenchido. O concern `RequiresCompleteProfile`, incluído no `ApplicationController`, dá a macro:

```ruby
require_complete_profile only: %i[ new create ]   # JobPostingsController
require_complete_profile only: :create            # JobApplicationsController
```

# Fluxo

1. Quem não cumpre é redirecionado (303) para o próximo passo com o alerta "Para publicar vagas e se candidatar, confirme seu e-mail e informe seu celular." (só os passos que faltam):
   - e-mail não confirmado → `/confirmar-email`;
   - e-mail confirmado sem celular → `/perfil`.
2. A URL de retorno fica em `session[:return_to_after_completing_profile]`. Em GET é a própria URL; em POST/DELETE, sem rota GET para voltar, é a home, e o controller pode trocar por `return_url_after_completing_profile` (a [candidatura](../dominio/candidatura.md) usa a página da vaga).
3. Cada passo concluído chama `redirect_to_next_profile_step`: vai ao passo seguinte ou, com o perfil completo, volta à URL guardada.

A conta criada pelo [Google](login-com-google.md) já nasce com o e-mail confirmado, então o gate só cobra o celular e leva direto ao perfil.

A chave de retorno é apagada ao entrar, ao sair e quando o perfil já estava completo antes de salvar (sobra de um fluxo abandonado, não um fluxo em andamento).

# Alerta no layout

O layout mostra um alerta "Completar perfil" para quem está logado com o perfil incompleto (`show_profile_pending_alert?`). Ele não aparece na tela de confirmação de e-mail, e no perfil só aparece enquanto o e-mail não estiver confirmado, porque ali a pessoa já está resolvendo o celular.

# Para testar

`bin/rails dev:usuario_teste[sem_celular]` e `bin/dev-browser up --sem-celular` criam conta com e-mail confirmado e sem celular (ver [dev-browser](../desenvolvimento/dev-browser.md)).
