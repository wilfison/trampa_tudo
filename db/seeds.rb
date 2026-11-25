# Idempotente: roda em qualquer ambiente sem duplicar registros.
# Só define a posição ao criar, para não desfazer ajustes feitos depois.

# Seções de vagas. "Outros" fica sempre no fim (position 99); a migration
# create_categories também cria essa, para receber as vagas antigas.
[
  "Construção",
  "Doméstico e limpeza",
  "Comércio e vendas",
  "Alimentação",
  "Agro e pesca",
  "Transporte",
  "Saúde e cuidados",
  "Educação",
  "Serviços gerais"
].each.with_index(1) do |name, position|
  Category.find_or_create_by!(slug: name.parameterize) do |category|
    category.name = name
    category.position = position
  end
end
Category.find_or_create_by!(slug: "outros") do |category|
  category.name = "Outros"
  category.position = 99
end

prainha = Municipality.find_or_create_by!(name: "Prainha", state: "PA")

# A sede (área urbana) fica no topo com position 0. As comunidades usam o
# padrão da coluna (1) e saem por nome (Locality.ordered: position, name).
prainha.localities.find_or_create_by!(name: "Prainha (Sede)") { it.position = 0 }

[
  "Jutuarana",
  "Pacoval",
  "Santa Maria do Uruará",
  "São Judas Tadeu",
  "Vista Alegre do Cupim"
].each do |name|
  prainha.localities.find_or_create_by!(name: name)
end
