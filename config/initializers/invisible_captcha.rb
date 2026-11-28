# Só o campo-isca. As checagens de tempo e de spinner guardam estado na sessão e
# barram gente de verdade: o formulário aberto em duas abas ou reenviado pelo "voltar".
InvisibleCaptcha.setup do |config|
  config.timestamp_enabled = false
  config.spinner_enabled = false
end
