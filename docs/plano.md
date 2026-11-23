# TrampaTudo - Plano de desenvolvimento

App web em Ruby on Rails onde pessoas criam conta, postam vagas de emprego e se candidatam a vagas de outras pessoas. Layout simples, no estilo de um fórum.

Cada etapa termina com um app funcional. As etapas seguintes adicionam recursos e melhoram o que já existe.

## Decisões do projeto

- **Conta única:** qualquer usuário pode postar vagas e se candidatar.
- **Candidatura em um clique:** sem mensagem nem currículo.
- **Contato:** o dono da vaga vê o nome do candidato e os botões "Ligar" e "WhatsApp". O número não aparece na tela. Cada clique registra a tentativa de contato (contador + data e hora da última).
- **Requisitos para postar ou se candidatar:** e-mail verificado por código, CPF válido e celular.
- **Vagas:** podem ter data limite e podem ser encerradas pelo dono.
- **Fora do escopo por enquanto:** verificação do celular por SMS.

## Stack

- Rails 8, PostgreSQL (container Docker), configuração via `dotenv-rails`
- Hotwire (Turbo + Stimulus)
- Autenticação nativa (`bin/rails g authentication`)
- Solid Queue para envio de e-mails
- Gems previstas: `phonelib`, `cpf_cnpj`, `pg_search`, `pagy`, `omniauth-google-oauth2`

## Nomes dos models

| Model | Papel |
|---|---|
| `User` | Conta |
| `JobPosting` | Vaga |
| `JobApplication` | Candidatura |

`JobPosting` e `JobApplication` evitam confusão com `ApplicationJob` (Active Job) e com a classe `Application` do próprio app.

---

## Etapa 1 - MVP funcional

**Objetivo:** criar conta, postar vaga, se candidatar e ver os candidatos.

- [ ] `rails new trampa_tudo -d postgresql`, dotenv e `database.yml`
- [ ] `bin/rails g authentication` (gera `User`, `Session`, login e reset de senha)
- [ ] Cadastro: o generator não cria signup, então adicionar `RegistrationsController`
- [ ] `User`: `name`, `email_address`, `password_digest`, `phone`
  - [ ] Normalizar telefone em E.164 com `phonelib` e validar como celular brasileiro
- [ ] `JobPosting`: `title`, `description`, `user_id`
  - [ ] CRUD; só o dono edita e apaga
  - [ ] Home lista as vagas em estilo fórum: título, autor, data, número de candidaturas
- [ ] `JobApplication`: `job_posting_id`, `user_id`
  - [ ] Índice único em `(job_posting_id, user_id)`
  - [ ] Validação: o dono não se candidata à própria vaga
  - [ ] `counter_cache` em `job_postings.job_applications_count`
- [ ] Página da vaga: botão "Candidatar-se"; para o dono, lista de candidatos (só nome)
- [ ] Layout base: cabeçalho, lista, formulários, mensagens flash
- [ ] Testes de model e um teste de sistema do fluxo principal

**Pronto quando:** dois usuários conseguem completar o fluxo postar → candidatar → ver candidato.

## Etapa 2 - Contato e ciclo de vida da vaga

**Objetivo:** o dono consegue contatar candidatos e as vagas têm prazo e encerramento.

- [ ] `JobApplication`: `contact_attempts_count` (default 0) e `last_contact_attempt_at`
- [ ] `POST /job_applications/:id/contact?channel=phone|whatsapp`
  - [ ] Autorizar apenas o dono da vaga
  - [ ] Incrementar o contador e gravar a data
  - [ ] Redirecionar para `tel:+55...` ou `https://wa.me/55...` (`allow_other_host: true`)
  - [ ] Usar `data-turbo="false"` nos botões, porque o Turbo não segue redirect para `tel:`
- [ ] Lista de candidatos mostra tentativas e data da última
- [ ] `JobPosting`: `deadline_on` (opcional) e `closed_at`
  - [ ] Scope `open`: `closed_at` nulo e prazo nulo ou não vencido
  - [ ] Home mostra só vagas abertas; candidatura bloqueada em vaga fechada
  - [ ] Ação "Encerrar vaga" para o dono
- [ ] Páginas "Minhas vagas" e "Minhas candidaturas"

**Atenção:** os links `tel:` e `wa.me` revelam o número ao dono no momento do clique. O número não é exibido no app, mas não fica de fato oculto.

## Etapa 3 - Verificação de e-mail e CPF

**Objetivo:** só contas completas postam ou se candidatam.

- [ ] Verificação de e-mail por código de 6 dígitos
  - [ ] Guardar só o digest do código, com expiração (ex.: 15 minutos)
  - [ ] Limite de tentativas por código
  - [ ] `rate_limit` no reenvio e na conferência
  - [ ] `users.email_verified_at`
  - [ ] Trocar o e-mail exige nova verificação
- [ ] CPF
  - [ ] Validar dígitos com `cpf_cnpj`
  - [ ] `encrypts :cpf, deterministic: true` (Active Record Encryption) e índice único
  - [ ] Nunca exibir o CPF completo; filtrar dos logs (`filter_parameters`)
- [ ] Concern `RequiresCompleteProfile` nos controllers de postar e candidatar
  - [ ] Exige e-mail verificado, CPF e celular
  - [ ] Redireciona para "Complete seu perfil" e volta à ação original depois
- [ ] Navegação e leitura das vagas continuam livres

## Etapa 4 - Categorias e busca

**Objetivo:** encontrar vagas como em seções de um fórum.

- [ ] `Category` (`name`, `slug`) com seeds iniciais; `job_postings.category_id`
- [ ] `job_postings.city` e `job_postings.state` (UF)
- [ ] Home com seções por categoria e página de cada categoria
- [ ] Busca full-text em título e descrição com `pg_search`
- [ ] Filtros: categoria, UF/cidade, abertas/encerradas
- [ ] Paginação com `pagy`
- [ ] Índices para os filtros e para a busca (GIN)

## Etapa 5 - Painel de admin

**Objetivo:** moderar o conteúdo.

- [ ] `users.admin` (boolean) e namespace `/admin` protegido
- [ ] Listar e buscar usuários e vagas
- [ ] Encerrar ou remover vaga
- [ ] Suspender conta (`users.suspended_at`): bloqueia login e esconde as vagas
- [ ] CRUD de categorias
- [ ] `Report`: denúncia de vaga por usuários, com fila de moderação
- [ ] `AdminAction`: log de quem fez o quê e quando

## Etapa 6 - Login com Google

**Objetivo:** criar ou vincular conta via OAuth.

- [ ] `omniauth-google-oauth2` + `omniauth-rails_csrf_protection`
- [ ] `Identity`: `user_id`, `provider`, `uid` (índice único em `provider, uid`)
- [ ] "Entrar com Google": cria conta com `email_verified_at` preenchido
- [ ] Se já existe conta com o mesmo e-mail, pedir login por senha antes de vincular
- [ ] Vincular e desvincular no perfil (não desvincular se a conta não tiver senha)
- [ ] `password_digest` passa a ser opcional
- [ ] Conta criada pelo Google ainda passa pelo gate de CPF e celular da etapa 3

---

## Futuro

- Verificação do celular por SMS ou WhatsApp (`users.phone_verified_at`)
- Notificações por e-mail (nova candidatura, vaga encerrada)
- Deploy em produção (Kamal já vem configurado no Rails 8)
- Contato sem revelar o número (chat interno ou número mascarado)
