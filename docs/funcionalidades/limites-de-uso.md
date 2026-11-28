---
type: Feature
title: Limites de uso (rate_limit)
description: Limites do rate_limit do Rails por ação, por IP ou por usuário, guardados no cache; em test só contam dentro de with_rate_limit_counting.
tags: [abuso, seguranca, testes]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-28T18:00:00Z
sources:
  - resource: ../../app/controllers/
  - resource: ../../test/test_helpers/rate_limit_test_helper.rb
---

# Visão geral

Todos os limites usam o `rate_limit` nativo do Rails, declarado no controller. Sem `by:`, a chave é o IP; com `by: -> { Current.user.id }`, é o usuário logado. A contagem vai para o `cache_store`: `memory_store` em development, Solid Cache em production e `null_store` em test.

# Tabela

| Ação | Limite | Chave | Ao estourar |
|---|---|---|---|
| Login (`SessionsController#create`) | 10 em 3 min | IP | volta ao login com "Muitas tentativas…" |
| Login na mesma conta (`name: "email"`) | 10 em 15 min | e-mail digitado (SHA-256, normalizado) | igual; segura o chute de senha vindo de muitos IPs. Conta as tentativas certas também, e quem erra de propósito trava o login do dono por até 15 min |
| Cadastro (`RegistrationsController#create`) | 10 em 3 min | IP | volta ao cadastro |
| Esqueci a senha (`PasswordsController#create`) | 10 em 3 min | IP | volta ao formulário; logado ("Definir senha"), volta ao perfil |
| Volta do Google (`OmniauthCallbacksController#create`) | 10 em 3 min | IP | volta ao login; logado, ao perfil ([login com Google](login-com-google.md)) |
| Concluir cadastro pelo Google (`GoogleRegistrationsController#create`) | 10 em 3 min | IP | volta ao login |
| Confirmar a senha para vincular o Google (`GoogleIdentitiesController#create`) | 10 em 15 min | usuário | volta ao perfil; mesma janela do login por conta, porque um chute certo também vincula o Google de quem chutou |
| Conferir código de e-mail | 10 em 3 min | usuário | volta à tela de confirmação |
| Reenviar código de e-mail (`name: "resend"`) | 3 em 15 min, contador separado do de conferir | usuário | volta à tela de confirmação |
| Salvar perfil; excluir a conta (`name: "destroy"`) | 10 em 3 min cada, contadores separados | usuário | volta ao perfil; limita o chute da senha atual por quem roubou a sessão |
| Publicar [vaga](../dominio/vaga.md) | 5 em 1 h | usuário | renderiza o formulário com o texto digitado, status 429 |
| Candidatar-se ([candidatura](../dominio/candidatura.md)) | 20 em 1 h | usuário | volta à vaga com alerta, 303 |
| Contatar candidato ([contato](../dominio/candidatura.md#contato)) | 30 em 1 h | usuário | volta à vaga com alerta, 303 |
| Denunciar vaga ([denúncia](../dominio/denuncia.md)) | 10 em 1 h | usuário | volta à vaga com alerta, 303 |

Nos limites por usuário o `before_action` da autenticação roda antes, então o `Current.user` já existe.

Dois `rate_limit` no mesmo controller com a mesma chave dividem o contador, mesmo com `only:` diferentes: a chave do cache é só o controller e o valor do `by:`. Para separar, um deles leva `name:`.

# Testes

Com `null_store` o `increment` devolve `nil` e o limite nunca dispara. Para testar um limite, envolva os pedidos em `with_rate_limit_counting` (`test/test_helpers/rate_limit_test_helper.rb`, incluído nos testes de integração), que troca o `increment` do cache por um `MemoryStore` só dentro do bloco. Ver [testes](../desenvolvimento/testes.md).
