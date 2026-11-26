---
type: Model
title: Categoria (Category)
description: Seção de vagas como as de um fórum; toda vaga tem uma, a home agrupa as vagas abertas por ela e cada uma tem página própria em /categorias/:slug.
resource: ../../app/models/category.rb
tags: [vagas]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-25T18:00:00Z
sources:
  - resource: ../../app/models/category.rb
  - resource: ../../app/controllers/categories_controller.rb
  - resource: ../../app/controllers/home_controller.rb
  - resource: ../../app/helpers/categories_helper.rb
  - resource: ../../db/seeds.rb
  - resource: ../../db/migrate/20261125150000_create_categories.rb
---

# Visão geral

A categoria agrupa as [vagas](vaga.md) como as seções de um fórum. Toda vaga tem uma (`belongs_to :category`, obrigatória). A home mostra uma seção por categoria com vaga aberta, e cada categoria tem página própria. As categorias iniciais vêm do seed, e o [admin](../funcionalidades/admin.md#categorias) cria, edita e remove.

# Schema

| Coluna | Tipo | Regra |
|---|---|---|
| `name` | string | obrigatório, `squish`, até 50 caracteres (`NAME_MAX_LENGTH`), único sem diferenciar maiúsculas (validação e índice único em `lower(name)`) |
| `slug` | string | obrigatório, único, até 50 caracteres, só minúsculas, números e hífen (`SLUG_FORMAT`); vai para `strip.downcase` no `before_validation` (não no `normalizes`, que valeria também nas consultas e faria `/categorias/CONSTRUCAO` responder); vazio é gerado do nome com `parameterize`, cortado em 50 |
| `position` | integer | ordem das seções (padrão 1); `Category.ordered` usa `position` e depois `name` |

`to_param` devolve o `slug` gravado (`slug_in_database`; num registro novo, o atribuído), para o form reexibido com slug inválido não mandar para uma URL que dá 404; então `category_path(category)` gera `/categorias/construcao`. `has_many :job_postings, dependent: :restrict_with_error`: categoria com vaga não é apagada.

# Seed

`db/seeds.rb` cria, de forma idempotente (`find_or_create_by!(slug:)`, posição só ao criar):

1. Construção
2. Doméstico e limpeza
3. Comércio e vendas
4. Alimentação
5. Agro e pesca
6. Transporte
7. Saúde e cuidados
8. Educação
9. Serviços gerais
10. Outros (position 99, sempre no fim)

A migration `create_categories` também cria "Outros" e põe nela as vagas que já existiam, antes de tornar `job_postings.category_id` obrigatório.

# Telas

| Tela | Rota | Regras |
|---|---|---|
| Home | `/` | uma seção (`ui.card`) por categoria com vaga `visible.open`, na ordem de `ordered`; cada uma com as 5 mais recentes (`HomeController::SECTION_LIMIT`), o total no badge e "Ver todas as N vagas" quando passa de 5; categoria sem vaga aberta não aparece |
| Categoria | `/categorias/:slug` (`categories#show`) | livre; vagas `visible.open` da categoria, mais novas primeiro, 20 por página (`pagy`, `ui.pagination`); o subtítulo traz o total (`@pagy.count`); slug inexistente dá 404; página além da última vai para a última; o botão "Filtrar" abre `/vagas?category=slug` ([busca e filtros](vaga.md#busca-e-filtros)) |
| Vaga | `/vagas/:id` | badge da categoria com link para a página dela |
| Formulário | `/vagas/nova`, `/vagas/:id/editar` | select obrigatório (`category_select`), na ordem de `ordered` |

- As 5 mais recentes de cada seção vêm numa consulta só: subquery com `ROW_NUMBER() OVER (PARTITION BY category_id ORDER BY created_at DESC)`, filtrada por `category_rank <= 5` (`HomeController#latest_per_category`).
- As seções saem das vagas carregadas, não da contagem por categoria: as duas são consultas separadas, e uma vaga que fecha entre elas não pode derrubar a home.
- O item de vaga das duas listas é o partial `job_postings/_list_item`.
