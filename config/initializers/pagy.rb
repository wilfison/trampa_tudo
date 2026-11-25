# Paginação das listas (ui.pagination). 20 por página é o padrão do pagy.
#
# Textos pelo I18n do Rails: o pt-BR.yml do app sobrescreve os do pagy.
Pagy.translate_with_the_slower_i18n_gem!

# Página além da última levanta erro, que o ApplicationController manda para a última página.
Pagy::OPTIONS[:raise_range_error] = true
