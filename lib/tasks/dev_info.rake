# Resumo do banco de dev para orientar testes sem `rails runner` avulso.
namespace :dev do
  desc "Resumo do banco de dev: localidades, contagens e usuarios de dev"
  task info: :environment do
    abort "Disponivel apenas fora de producao" if Rails.env.production?

    puts "Banco: #{ActiveRecord::Base.connection.current_database}"
    puts

    puts "LOCALIDADES (id | nome | usuarios)"
    counts = User.group(:locality_id).count
    Municipality.includes(:localities).order(:name).each do |municipality|
      puts "  #{municipality.name}/#{municipality.state} (municipio #{municipality.id})"
      municipality.localities.each do |locality|
        puts "    #{locality.id} | #{locality.name} | #{counts.fetch(locality.id, 0)}"
      end
    end
    puts

    puts "TOTAIS (model | quantidade | ultimo id)"
    [ User, Session ].each do |model|
      puts "  #{model.name} | #{model.count} | #{model.maximum(:id) || '-'}"
    end
    puts

    devs = User.where("email_address LIKE 'dev\\_%@example.com'").order(created_at: :desc).limit(3)
                .pluck(:email_address)
    puts "USUARIOS DE DEV RECENTES: #{devs.presence&.join(', ') || 'nenhum (rode bin/rails dev:usuario_teste)'}"
    puts
    puts "Para navegar: bin/dev-browser up [--sem-celular]"
  end
end
