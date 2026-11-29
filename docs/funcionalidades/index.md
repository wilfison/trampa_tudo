# Funcionalidades

Fluxos do app que atravessam mais de um model ou controller.

* [Rotas](rotas.md) - Mapa das URLs em português do app, com o controller e quem pode acessar cada uma.
* [Autenticação, cadastro e senha](autenticacao.md) - Login por e-mail e senha com sessão em cookie assinado, cadastro próprio, redefinição de senha e troca de e-mail com a senha atual.
* [Login com Google](login-com-google.md) - Entrar, criar conta e vincular a conta do Google pelo OmniAuth; a conta é reconhecida pelo uid, nunca pelo e-mail, e vincular a uma conta existente sempre pede a senha dela.
* [Verificação de e-mail por código](verificacao-de-email.md) - Código de 6 dígitos enviado por e-mail, guardado como HMAC, válido por 15 minutos e com 5 tentativas.
* [Gate de perfil completo (RequiresCompleteProfile)](perfil-completo.md) - Exige e-mail confirmado e celular para publicar vaga e se candidatar, leva ao passo que falta e volta à página original.
* [Limites de uso (rate_limit)](limites-de-uso.md) - Limites do rate_limit do Rails por ação, por IP ou por usuário, guardados no cache; em test só contam dentro de with_rate_limit_counting.
* [LGPD básica (termos, privacidade e exclusão da conta)](lgpd.md) - Páginas públicas de termos de uso e política de privacidade, aceite obrigatório no cadastro e exclusão da própria conta com a senha atual.
* [Trilha de auditoria (AuditEvent)](auditoria.md) - Tabela audit_events que registra quem fez o quê e quando nas ações de moderação e de conta, com tela só de leitura em /admin/auditoria.
* [PWA (app instalável e página offline)](pwa.md) - Manifest e service worker do Rails servidos em /manifest.json e /service-worker.js; o service worker só guarda a página offline, e uma faixa nas telas do celular convida a instalar o app.
* [Notificações por e-mail e push](notificacoes.md) - Avisos ao dono da vaga (nova candidatura, prazo acabando, vaga vencida, encerrada pela moderação) e aos candidatos (vaga encerrada pelo dono ou vencida), por e-mail e por Web Push, com a regra de cada evento numa classe Notification conferida de novo na hora do envio.
* [Painel de admin mínimo](admin.md) - Namespace /admin, invisível (404) para quem não é admin, para remover vagas e suspender ou reativar contas.
