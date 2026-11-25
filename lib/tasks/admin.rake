# O primeiro admin nasce aqui: não há tela para dar ou tirar o papel.
namespace :admin do
  find_user = lambda do |args, task|
    abort %(uso: bin/rails "admin:#{task}[email]") if args[:email].blank?

    User.find_by(email_address: args[:email].strip.downcase) || abort("Nenhuma conta com o e-mail #{args[:email]}")
  end

  desc "Torna admin a conta do e-mail informado"
  task :promover, [ :email ] => :environment do |_, args|
    user = find_user.call(args, "promover")
    user.update!(admin: true)
    puts "#{user.name} (#{user.email_address}) agora é admin."
  end

  desc "Tira o papel de admin da conta do e-mail informado"
  task :rebaixar, [ :email ] => :environment do |_, args|
    user = find_user.call(args, "rebaixar")
    user.update!(admin: false)
    puts "#{user.name} (#{user.email_address}) não é mais admin."
  end
end
