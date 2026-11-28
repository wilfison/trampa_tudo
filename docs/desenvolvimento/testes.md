---
type: Guide
title: Testes
description: Minitest com fixtures, bin/suite para rodar com saída curta, testes de sistema no Chrome headless e os helpers de sessão, rate limit e Bullet.
resource: ../../test/
tags: [testes]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-28T18:00:00Z
sources:
  - resource: ../../bin/suite
  - resource: ../../test/test_helper.rb
  - resource: ../../test/application_system_test_case.rb
  - resource: ../../config/environments/test.rb
---

# Rodar

```sh
bin/suite [CAMINHOS] [--fail-fast]       # imprime só o total e as falhas (log completo em tmp/suite.log)
bin/suite test/models/user_test.rb:12    # um arquivo / um teste pela linha
bin/rails test:system                    # testes de sistema (ou bin/suite test/system)
```

`bin/suite` roda `bin/rails test` (sem os de sistema), mostra a linha de totais e os comandos `bin/rails test arquivo:linha` que falharam. `SUITE_LOG` troca o caminho do log. Os testes rodam em paralelo (`parallelize(workers: :number_of_processors)`).

# Organização

| Pasta | O que cobre |
|---|---|
| `test/models/` | models e o concern `User::EmailVerification` |
| `test/controllers/` | integração por controller, o gate de [perfil completo](../funcionalidades/perfil-completo.md) e o acesso ao [admin](../funcionalidades/admin.md) |
| `test/components/ui/` | componentes `ui.*`, filhos de `ComponentTestCase` (ver [componentes de UI](../componentes-ui.md#criar-um-componente-novo)) |
| `test/helpers/`, `test/mailers/` | helpers de telefone e `ui`, mailer de verificação (com previews) |
| `test/system/job_flow_test.rb` | fluxo principal: publicar → candidatar → ver candidato |

Fixtures em `test/fixtures/` (`maria`, `joao`, `ana`, `lucas`, `carla`, `paulo`, com um admin entre eles). A senha de todos é `password`, menos `rita`, a conta criada pelo Google, sem senha e com a identidade `rita_google`; `maria` também tem o Google vinculado (`maria_google`).

# Helpers

- `sign_in_as(user)` / `sign_out` (`test/test_helpers/session_test_helper.rb`): nos testes de integração criam a sessão e gravam o cookie assinado; nos de sistema, logam pelo formulário.
- `mock_google(uid:, email:, name:, email_verified:)`, `mock_google_identity(identity)`, `mock_google_failure` e `sign_in_with_google` (`test/test_helpers/google_login_test_helper.rb`): em test o OmniAuth roda em modo de teste e nunca fala com o Google; o `POST /auth/google_oauth2` volta direto ao callback com a conta do mock, limpo no teardown. Valem também nos testes de sistema. Ver [login com Google](../funcionalidades/login-com-google.md).
- `with_rate_limit_counting { ... }` (`test/test_helpers/rate_limit_test_helper.rb`): em test o cache é `:null_store` e o `rate_limit` nunca dispara; dentro do bloco a contagem vai para um `MemoryStore`. Ver [limites de uso](../funcionalidades/limites-de-uso.md).

# Testes de sistema

Capybara + Selenium no Chrome headless (1400×1000), em `test/application_system_test_case.rb`:

- Remendo do reset: o Capybara 3.40 limpa o navegador com `Storage.clearDataForOrigin` e origin `"*"`, que o Chrome recente recusa; a chamada é trocada pela limpeza de cookies (o que o app guarda é a sessão). Tirar quando o Capybara corrigir.
- O gerenciador de senhas do Chrome fica desligado: o aviso de "senha vazada" (a das fixtures é `password`) às vezes engolia o clique seguinte.

# Bullet

Em test, N+1 levanta erro (`Bullet.raise`) nos testes de integração; eager load sem uso e counter cache não são cobrados. O Bullet só vê N+1 com 2 ou mais registros, então teste de tela que lista ou percorre associação precisa deles.
