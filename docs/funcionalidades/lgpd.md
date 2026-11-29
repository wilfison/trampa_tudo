---
type: Feature
title: LGPD básica (termos, privacidade e exclusão da conta)
description: Páginas públicas de termos de uso e política de privacidade, aceite obrigatório no cadastro e exclusão da própria conta com a senha atual.
resource: ../../app/controllers/legal_controller.rb
tags: [conta, lgpd]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T23:30:00Z
sources:
  - resource: ../../app/controllers/legal_controller.rb
  - resource: ../../app/views/legal/
  - resource: ../../app/controllers/registrations_controller.rb
  - resource: ../../app/controllers/profiles_controller.rb
  - resource: ../../app/models/user.rb
  - resource: ../../app/mailers/application_mailer.rb
---

# Visão geral

Três peças: os textos legais (`/termos` e `/privacidade`), o aceite deles no cadastro e a exclusão da conta pelo próprio [usuário](../dominio/usuario.md). Os textos são um **rascunho genérico**, sem revisão jurídica: cada página mostra o aviso do partial `legal/_draft_notice`, que sai quando o texto for revisado e o canal de contato do responsável pelos dados for definido.

# Textos legais

- `LegalController#terms` e `#privacy`, com `allow_unauthenticated_access`; o texto fica direto na view HAML (`app/views/legal/`), sem banco.
- O rodapé do layout leva às duas páginas em todas as telas.
- A política diz o que vem do Google no login (nome, e-mail e o identificador da conta, nunca a senha do Google) e que o vínculo entra nos registros de acesso de 6 meses.
- Mudou o texto: atualize a data de "Última atualização" no `page_header` da página.

# Aceite no cadastro

- O checkbox `terms_of_service` do cadastro é obrigatório (`required` no HTML e validação no model). Os links do rótulo abrem em outra aba, para não perder o formulário.
- A validação `acceptance` roda só nos contextos `:registration` (`@user.save(context: :registration)` no `RegistrationsController`) e `:google_registration` (a tela "Concluir cadastro" do [login com Google](login-com-google.md)), com `allow_nil: false`: um pedido sem a chave também é barrado.
- O `before_create` grava `users.terms_accepted_at` quando o aceite veio.
- Contas criadas fora do cadastro (fixtures, seed, `dev:usuario`) e as que existiam antes dos termos ficam com `terms_accepted_at` nulo. Ninguém é obrigado a aceitar de novo no login.

# Exclusão da conta

- Seção "Excluir conta" no fim de `/perfil`, num form próprio (`DELETE /perfil`, `ProfilesController#destroy`), fora do form do perfil, porque form aninhado é HTML inválido.
- Pede a senha atual, como a troca de e-mail, e tem `data-turbo-confirm` no botão. Senha errada volta ao perfil com alerta e não apaga nada. A conta sem senha (criada pelo Google) vê só o aviso para definir uma senha antes ([conta sem senha](autenticacao.md#conta-sem-senha)).
- Tem [limite de uso](limites-de-uso.md) próprio (`name: "destroy"`): 10 tentativas em 3 minutos por usuário, sem dividir o contador com a edição do perfil.
- Chama `@user.destroy!` e só depois apaga o cookie: se a exclusão falhar, a pessoa continua logada. Os `dependent: :destroy` do `User` apagam:
  - os vínculos com o Google (`identities`);
  - as sessões (cada uma guarda IP e navegador; fora da exclusão da conta, somem ao sair ou depois de 30 dias sem uso, como diz a política de privacidade);
  - as assinaturas de [push](notificacoes.md#assinatura) (endereço de notificação e navegador de cada aparelho), que também somem com a sessão em que foram feitas ou ao desativar;
  - as [vagas](../dominio/vaga.md), e com elas as candidaturas que receberam (`dependent: :delete_all` em `JobPosting`);
  - as [candidaturas](../dominio/candidatura.md) da pessoa, uma a uma, para o `counter_cache` das vagas dos outros baixar;
  - as [denúncias](../dominio/denuncia.md) que a pessoa fez (`dependent: :delete_all`).
- Antes da cascata, o `before_destroy` do `User` anonimiza a [trilha de auditoria](auditoria.md#retenção-e-lgpd): saem os eventos de conta da pessoa (login, senha, e-mail), e os demais ficam sem autor, IP e nome. O evento `account.destroy` guarda só o id da conta e a data.
- A política de privacidade diz que a denúncia guarda motivo e detalhe e que só o admin vê quem denunciou.
- Não há e-mail de confirmação nem prazo de arrependimento: a exclusão é imediata.
- E-mail ainda na fila para a conta apagada (código de verificação, aviso de troca) é descartado: o `ApplicationMailer` faz `rescue_from ActiveJob::DeserializationError`, que o `MailDeliveryJob` repassa ao mailer.
