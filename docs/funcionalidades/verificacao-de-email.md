---
type: Feature
title: Verificação de e-mail por código
description: Código de 6 dígitos enviado por e-mail, guardado como HMAC, válido por 15 minutos e com 5 tentativas.
resource: ../../app/models/user/email_verification.rb
tags: [e-mail, seguranca, perfil, concorrencia]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T20:00:00Z
sources:
  - resource: ../../app/models/user/email_verification.rb
  - resource: ../../app/controllers/email_verifications_controller.rb
  - resource: ../../app/mailers/email_verification_mailer.rb
---

# Visão geral

O e-mail confirmado é metade do [perfil completo](perfil-completo.md). A lógica fica no concern `User::EmailVerification` (incluído em [User](../dominio/usuario.md)) e a tela em `/confirmar-email` (`EmailVerificationsController`).

# Como funciona

1. O código é gerado **dentro do mailer** (`EmailVerificationMailer#code`), quando o job roda, para não ir em claro nos argumentos do job gravados pelo Solid Queue. Ele é enviado no cadastro, no reenvio e na troca de e-mail.
2. `generate_email_verification_code!` sorteia 6 dígitos, grava o digest, a hora do envio e zera as tentativas. Um código novo invalida o anterior.
3. `verify_email_code(code)` ignora o que não é dígito e devolve um destes símbolos:

| Resultado | Quando | Mensagem na tela |
|---|---|---|
| `:verified` | código certo | "E-mail confirmado." |
| `:invalid` | código errado | "Código incorreto. Restam N tentativas." ("Resta 1 tentativa"; na última, "As tentativas acabaram: peça um novo código.") |
| `:expired` | mais de 15 minutos (`CODE_EXPIRES_IN`) | "O código venceu." |
| `:too_many_attempts` | 5 tentativas usadas (`CODE_MAX_ATTEMPTS`) | "As tentativas com este código acabaram." |
| `:missing` | nenhum código pendente | "Nenhum código pendente." |

Ao confirmar, grava `email_verified_at` e apaga o digest. Trocar o `email_address` zera tudo num `before_update`, e a conta precisa confirmar de novo.

# Decisões

- **HMAC com chave do app:** o banco guarda `HMAC-SHA256` com chave derivada do `secret_key_base` (`key_generator.generate_key("email_verification_code")`). Com só um milhão de códigos possíveis, um digest sem segredo (bcrypt, SHA) que vazasse seria quebrado por força bruta. A comparação usa `secure_compare`.
- **Tentativas contadas no `WHERE` do UPDATE:** o incremento só acontece se `email_verification_attempts < 5`, então duas conferências simultâneas não passam do limite.
- **Limites de uso** por usuário: 10 conferências em 3 minutos e 3 reenvios em 15 minutos (ver [limites de uso](limites-de-uso.md)).
- Usuário já verificado que abre a tela é mandado para a home, ou para o próximo passo se estava [completando o perfil](perfil-completo.md).

# E-mails

| Mailer | Assunto | Destino |
|---|---|---|
| `EmailVerificationMailer#code` | "Confirme seu e-mail no Trampa Tudo" | e-mail atual |
| `EmailVerificationMailer#email_changed` | "O e-mail da sua conta no Trampa Tudo foi trocado" | e-mail anterior |

Entrega e conferência em desenvolvimento: [e-mail](../infraestrutura/e-mail.md).
