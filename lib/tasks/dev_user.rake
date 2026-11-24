# Usuarios descartaveis para verificacao manual ou automatizada (bin/dev-browser).
# Saida em JSON numa unica linha do stdout: scripts e agentes leem com jq sem depender
# do formato do texto. Avisos do Rails vao para stderr.
namespace :dev do
  desc "Cria um usuario de testes (com celular por padrao, ou sem_celular) e imprime email/senha em JSON"
  task :usuario_teste, [ :perfil ] => :environment do |_, args|
    abort "Disponivel apenas fora de producao" if Rails.env.production?

    perfil = (args[:perfil].presence || "completo").to_s
    abort "perfil desconhecido: #{perfil} (use completo ou sem_celular)" unless %w[completo sem_celular].include?(perfil)

    locality = Locality.ordered.first
    abort "Nenhuma localidade no banco: rode bin/rails db:seed" unless locality

    sufixo = SecureRandom.alphanumeric(6).downcase
    senha = "dev-#{SecureRandom.alphanumeric(8)}"
    # example.com e reservado: mesmo fora do MailHog, nenhum e-mail chega a alguem.
    user = User.create!(
      name: "Dev #{sufixo}",
      email_address: "dev_#{sufixo}@example.com",
      password: senha,
      locality: locality,
      email_verified_at: Time.current,
      phone: ("+55939#{rand(10**8).to_s.rjust(8, '0')}" if perfil == "completo")
    )

    puts JSON.generate(email: user.email_address, senha: senha, usuario_id: user.id, perfil: perfil,
                       localidade: locality.name)
  end
end
