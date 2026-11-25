---
type: Model
title: Localização (Municipality e Locality)
description: Município e suas localidades (sede e comunidades); usuário e vaga apontam só para a localidade.
resource: ../../app/models/locality.rb
tags: [localizacao]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-24T12:00:00Z
sources:
  - resource: ../../app/models/municipality.rb
  - resource: ../../app/models/locality.rb
  - resource: ../../db/seeds.rb
  - resource: ../../app/helpers/localities_helper.rb
---

# Visão geral

O app atende um único município, Prainha/PA, dividido em **localidades**: a sede (área urbana) e as comunidades. O [usuário](usuario.md) e a [vaga](vaga.md) guardam só o `locality_id`; o município vem por `locality.municipality`, sem coluna própria.

`Municipality` existe para permitir mais municípios depois, mas hoje nenhum formulário mostra município: o helper `locality_select` (`LocalitiesHelper`) lista só as localidades, na ordem de `Locality.ordered` (`position`, depois `name`).

# Schema

`municipalities`

| Coluna | Tipo | Regra |
|---|---|---|
| `name` | string | obrigatório, `squish`; único por `state` sem diferenciar maiúsculas (índice `lower(name), state`) |
| `state` | string(2) | UF, obrigatória, normalizada para maiúsculas, formato `/\A[A-Z]{2}\z/` |

`localities`

| Coluna | Tipo | Regra |
|---|---|---|
| `name` | string | obrigatório, `squish`; único por município sem diferenciar maiúsculas (índice `municipality_id, lower(name)`) |
| `municipality_id` | bigint | FK obrigatória |
| `position` | integer | padrão 1, inteiro ≥ 0; a sede usa 0 para ficar no topo |

Apagar município com localidades, ou localidade com usuários ou vagas, falha (`dependent: :restrict_with_error`).

# Seed

`db/seeds.rb` é idempotente (`find_or_create_by!`) e roda em qualquer ambiente: cria Prainha/PA, a localidade "Prainha (Sede)" com `position: 0` e as comunidades Jutuarana, Pacoval, Santa Maria do Uruará, São Judas Tadeu e Vista Alegre do Cupim (com o `position` padrão, ordenadas por nome). A posição só é definida na criação, para não desfazer ajuste manual. O CI confere o seed com `db:seed:replant` (ver [qualidade](../desenvolvimento/qualidade.md)).

# Formulários

O erro do `belongs_to :locality` fica em `:locality`, não em `:locality_id`, então o `field_error_proc` não marca o select; por isso o `locality_select` acrescenta a classe `is-invalid` por conta própria.
