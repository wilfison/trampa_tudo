---
type: Plan
title: Plano de desenvolvimento
description: Ideia inicial, decisões e etapas planejadas do Trampa Tudo; é um guia, não uma especificação, e qualquer decisão pode mudar antes da implementação.
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T12:00:00Z
---

# Trampa Tudo - Plano de desenvolvimento

App web em Ruby on Rails onde pessoas criam conta, postam vagas de emprego e se candidatam a vagas de outras pessoas. Layout simples, no estilo de um fórum.

Cada etapa termina com um app funcional. As etapas seguintes adicionam recursos e melhoram o que já existe.

Por enquanto o projeto é uma prova de conceito: o deploy em produção fica para o fim (ver "Futuro").

## Decisões do projeto

- **Conta única:** qualquer usuário pode postar vagas e se candidatar.
- **Candidatura em um clique:** sem mensagem nem currículo. O dono da vaga decide quem contatar pelo perfil do candidato (nome, localidade e uma bio curta).
- **Contato:** o dono da vaga vê o perfil do candidato e os botões "Ligar" e "WhatsApp". O número não aparece na tela. Cada clique registra a tentativa de contato (contador + data e hora da última). O candidato é avisado, ao se candidatar, de que o dono poderá contatá-lo por telefone.
- **Requisitos para postar ou se candidatar:** e-mail verificado por código e celular.
- **Sem CPF:** validar só os dígitos não prova identidade e traz atrito e dado sensível sem benefício real. Pode voltar se houver validação em serviço externo (ver "Futuro").
- **Localização:** o app atende um único município (Prainha/PA), dividido em localidades: a cidade (área urbana) e as comunidades. Usuário e vaga escolhem só a localidade (a vaga sugere a do autor, que pode trocar por qualquer outra); o município não aparece como escolha enquanto houver apenas um. O model `Municipality` existe desde o início para permitir expansão depois, sem ser prioridade.
- **Vagas:** sempre têm prazo (padrão de 30 dias, renovável) e podem ser encerradas pelo dono. Assim nenhuma vaga fica aberta para sempre.
- **Proteção contra abuso antes do contato:** verificação de e-mail, limites de uso e moderação mínima vêm antes de o app expor o telefone dos candidatos.
- **Fora do escopo por enquanto:** verificação do celular por SMS.

## Stack

- Rails 8, PostgreSQL (container Docker), configuração via gem `dotenv`
- Hotwire (Turbo + Stimulus), templates em HAML, Bootstrap 5
- Autenticação nativa (`bin/rails g authentication`)
- Solid Queue para envio de e-mails
- Gems previstas: `rails-i18n`, `pagy`, `omniauth-google-oauth2`
- Sem gem, com implementação própria: validação de telefone, busca full-text, autorização (checagens no controller), slug (`to_param`) e painel de admin

## Nomes dos models

| Model | Papel |
|---|---|
| `User` | Conta |
| `JobPosting` | Vaga |
| `JobApplication` | Candidatura |
| `Municipality` | Município (só Prainha/PA no início) |
| `Locality` | Localidade do município: a cidade (área urbana) ou uma comunidade |

`JobPosting` e `JobApplication` evitam confusão com `ApplicationJob` (Active Job) e com a classe `Application` do próprio app.

---

## Etapa 1 - MVP funcional

**Objetivo:** criar conta, postar vaga, se candidatar e ver os candidatos.

- [x] `rails new trampa_tudo -d postgresql`, dotenv e `database.yml`
- [x] pt-BR desde o início: `rails-i18n`, `config.i18n.default_locale = :"pt-BR"` e `config.time_zone = "Brasilia"`
- [x] Localização
  - [x] `Municipality`: `name`, `state` (UF), índice único em `(name, state)`
  - [x] `Locality`: `name`, `municipality_id`, `position` (ordem na lista, com a cidade primeiro), índice único em `(municipality_id, name)`
  - [x] Seed idempotente cria Prainha/PA, a localidade "Prainha (Sede)" e as comunidades
  - [x] Formulários mostram só o select de localidade; sem select de município enquanto houver um só
- [x] `bin/rails g authentication` (gera `User`, `Session`, login e reset de senha)
- [x] Cadastro: o generator não cria signup, então adicionar `RegistrationsController`
- [x] `User`: `name`, `email_address`, `password_digest`, `phone`, `locality_id`, `bio` (opcional, até 280 caracteres); localidade obrigatória e celular opcional no cadastro (o gate da etapa 2 cobra o celular)
  - [x] Normalizar telefone em E.164 com `normalizes` (só dígitos, prefixo `+55`), sem gem
  - [x] Validar como celular brasileiro por regex: DDD, 9 e oito dígitos
  - [x] Página "Meu perfil" para editar os dados
- [x] `JobPosting`: `title`, `description`, `user_id`, `locality_id`, `employment_type` (CLT, temporário, freela, bico, diária), `work_mode` (presencial, remoto, híbrido), `salary` (texto livre, opcional)
  - [x] A localidade vem pré-selecionada com a do autor, mas ele pode escolher qualquer outra
  - [x] O município da vaga vem da localidade (`locality.municipality`), sem coluna própria
  - [x] CRUD; só o dono edita e apaga
  - [x] Home lista as vagas em estilo fórum: título, localidade, tipo, autor e data
  - [x] Número de candidaturas na home (vem com `JobApplication`)
- [x] `JobApplication`: `job_posting_id`, `user_id`
  - [x] Índice único em `(job_posting_id, user_id)`
  - [x] Validação: o dono não se candidata à própria vaga
  - [x] `counter_cache` em `job_postings.job_applications_count`
  - [x] O candidato pode retirar a candidatura (apaga o registro)
- [x] Página da vaga: botão "Candidatar-se"; para o dono, lista de candidatos (nome, localidade e bio)
- [x] Layout base: cabeçalho, lista, formulários, mensagens flash
- [x] Testes de model e um teste de sistema do fluxo principal

**Pronto quando:** dois usuários conseguem completar o fluxo postar → candidatar → ver candidato. Concluída: coberto pelo teste de sistema `test/system/job_flow_test.rb`.

## Etapa 2 - Verificação de e-mail e proteção contra abuso

**Objetivo:** só contas verificadas postam ou se candidatam, e já existe o mínimo para conter abuso antes de liberar o contato.

- [x] Verificação de e-mail por código de 6 dígitos
  - [x] Guardar só o digest do código (HMAC com chave do app), com expiração de 15 minutos
  - [x] Limite de 5 tentativas por código
  - [x] `rate_limit` no reenvio e na conferência
  - [x] `users.email_verified_at`
  - [x] Trocar o e-mail (no perfil, com a senha atual) exige nova verificação
- [x] Concern `RequiresCompleteProfile` nos controllers de postar e candidatar
  - [x] Exige e-mail verificado e celular
  - [x] Redireciona para o passo que falta (confirmar e-mail, depois celular no perfil) e volta à página original depois
- [x] Navegação e leitura das vagas continuam livres
- [x] `rate_limit` em cadastro, login, criação de vaga (5 por hora) e candidatura (20 por hora)
- [x] Admin mínimo
  - [x] `users.admin` (boolean) e namespace `/admin` protegido (404 para quem não é admin; papel dado por `bin/rails admin:promover[email]`)
  - [x] Remover vaga (lista das 50 vagas mais recentes)
  - [x] Suspender e reativar conta (`users.suspended_at`, lista das 50 contas mais recentes com busca): bloqueia login, encerra as sessões e esconde as vagas e as candidaturas
- [x] LGPD básica
  - [x] Páginas de termos de uso e política de privacidade, com aceite no cadastro (`users.terms_accepted_at`; texto ainda é rascunho, sem revisão jurídica)
  - [x] Excluir a própria conta, com a senha atual: apaga também as vagas e candidaturas do usuário

## Etapa 3 - Contato e ciclo de vida da vaga

**Objetivo:** o dono consegue contatar candidatos e as vagas têm prazo e encerramento.

- [x] Aviso no botão "Candidatar-se": o dono da vaga poderá ligar ou mandar WhatsApp
- [x] `JobApplication`: `contact_attempts_count` (default 0) e `last_contact_attempt_at`
- [x] `POST /candidaturas/:id/contato?channel=phone|whatsapp`
  - [x] Autorizar apenas o dono da vaga (vale também com a vaga encerrada)
  - [x] Incrementar o contador e gravar a data
  - [x] `rate_limit` de 30 contatos por hora
  - [x] Redirecionar para `tel:+55...` ou `https://wa.me/55...` (`allow_other_host: true`)
  - [x] Usar `data-turbo="false"` nos botões, porque o Turbo não segue redirect para `tel:`
- [x] Lista de candidatos mostra tentativas e data da última
- [x] `JobPosting`: `deadline_on` (obrigatório, padrão hoje + 30 dias, máximo 60) e `closed_at`
  - [x] Scope `open`: `closed_at` nulo e prazo não vencido
  - [x] Home mostra só vagas abertas; candidatura bloqueada em vaga fechada
  - [x] Ações "Encerrar vaga" e "Renovar prazo" para o dono (renovar põe o prazo em hoje + 30 e reabre a vaga encerrada)
- [x] Páginas "Minhas vagas" e "Minhas candidaturas" (esta mostra se cada vaga segue aberta ou foi encerrada)

**Atenção:** os links `tel:` e `wa.me` revelam o número ao dono no momento do clique. O número não é exibido no app, mas não fica de fato oculto.

## Etapa 4 - Categorias e busca

**Objetivo:** encontrar vagas como em seções de um fórum.

- [x] `Category` (`name`, `slug`, `position`) com seeds iniciais; `job_postings.category_id` obrigatório (vagas antigas em "Outros")
- [x] Home com seções por categoria (5 vagas cada, com "ver todas") e página de cada categoria (`/categorias/:slug`)
- [x] Busca full-text em título e descrição, sem gem (lista nova `/vagas`)
  - [x] Scope em `JobPosting` com `to_tsvector('portuguese', ...)` e `websearch_to_tsquery`
  - [x] Extensão `unaccent` do PostgreSQL para ignorar acentos (coluna `search_vector` preenchida no `before_save`, porque `unaccent` não é IMMUTABLE)
- [x] Filtros: categoria, localidade, tipo, modalidade, abertas/encerradas (`JobPosting::Filter`; abertas por padrão)
- [x] Paginação com `pagy` (20 por página: categoria, minhas vagas, minhas candidaturas e admin)
- [x] Índices para os filtros e para a busca (GIN)
- [x] SEO
  - [x] URL da vaga com slug (`/vagas/123-titulo-da-vaga`); slug velho ou só o id dá 301 para a canônica
  - [x] Meta tags e marcação `JobPosting` do schema.org (JSON-LD), para aparecer no Google Vagas; vaga fechada fica sem JSON-LD e com `noindex`
  - [ ] Sitemap (fica para o deploy)

## Etapa 5 - Admin completo e denúncias

**Objetivo:** moderar o conteúdo com fila e histórico.

- [x] Listar e buscar usuários e vagas
- [x] Encerrar vaga (além de remover, que já existe desde a etapa 2)
- [x] CRUD de categorias
- [x] `Report`: denúncia de vaga por usuários, com fila de moderação
- [x] `AuditEvent`: log de quem fez o quê e quando

## Etapa 6 - Login com Google

**Objetivo:** criar ou vincular conta via OAuth.

- [x] `omniauth-google-oauth2` + `omniauth-rails_csrf_protection`
- [x] `Identity`: `user_id`, `provider`, `uid` (índice único em `provider, uid`)
- [x] "Entrar com Google": cria conta com `email_verified_at` preenchido
- [x] Se já existe conta com o mesmo e-mail, pedir login por senha antes de vincular
- [x] Vincular e desvincular no perfil (não desvincular se a conta não tiver senha)
- [x] `password_digest` passa a ser opcional
- [x] Conta criada pelo Google ainda passa pelo gate de celular da etapa 2

Concluída: a conta nova passa por uma tela "Concluir cadastro" (localidade e aceite dos termos), vincular pelo perfil também pede a senha, e a conta sem senha define uma pelo link de redefinição antes de trocar o e-mail ou excluir a conta ([login com Google](funcionalidades/login-com-google.md)). O login real no Google fica para conferir com as credenciais de verdade.

## Etapa 7 - PWA e notificações

**Objetivo:** o app pode ser instalado no celular e avisa o usuário do que acontece com as vagas e candidaturas dele.

- [x] PWA
  - [x] Ativar as rotas `manifest` e `service-worker` (`rails/pwa`) e o `link rel="manifest"` no `layouts/_head`
  - [x] Manifest com nome, cores e ícones do app (192 e 512 px, com versão maskable) e atalhos "Ver vagas" e "Publicar vaga"
  - [x] Service worker com página offline simples; sem cache de páginas com dado do usuário
  - [x] Faixa "Instalar o app" em todas as telas, só no celular, que pode ser dispensada por 30 dias (`beforeinstallprompt`, com instrução manual no iOS)
- [x] Notificações por e-mail (Solid Queue, `deliver_later`)
  - [x] Nova candidatura, para o dono da vaga
  - [x] Vaga encerrada ou com prazo vencendo, para o dono (com link para renovar)
  - [x] Vaga encerrada, para os candidatos
  - Lembrete 3 dias antes do prazo e aviso no vencimento; o encerramento pela moderação avisa só o dono ([notificações](funcionalidades/notificacoes.md))
- [x] Notificações push (Web Push com chaves VAPID, sem serviço pago)
  - [x] `PushSubscription` (`user_id`, `endpoint`, chaves), pedida só depois de uma ação do usuário
  - [x] Os mesmos eventos do e-mail; assinatura expirada (410) é apagada
  - Chaves pelo módulo `Vapid` (credentials em production, ENV em dev e test); a assinatura fica presa à sessão de login; ativar no perfil ou no convite depois de publicar ou se candidatar ([push](funcionalidades/notificacoes.md#push))
- [ ] Preferências no perfil: ligar e desligar cada aviso por canal (e-mail e push)

**Atenção:** e-mail e push de verdade só funcionam no deploy (provedor de e-mail e HTTPS); antes disso, conferir pelo MailHog e pelo `localhost`, que o navegador aceita como contexto seguro.

---

## Futuro

- Mais municípios: select de município nos formulários e filtros, e home por município
- Deploy em produção (Kamal já vem configurado no Rails 8); exige contratar hospedagem e um provedor de envio de e-mail
- Verificação do celular por SMS ou WhatsApp (`users.phone_verified_at`)
- CPF, se houver validação em serviço externo que justifique coletar o dado
- Contato sem revelar o número (chat interno ou número mascarado)
