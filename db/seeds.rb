# Idempotente: roda em qualquer ambiente sem duplicar registros.
# Só define a posição ao criar, para não desfazer ajustes feitos depois.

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
