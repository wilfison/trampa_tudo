namespace :vapid do
  desc "Gera um par de chaves VAPID e imprime as linhas do .env"
  task :gerar do
    require "web-push"

    key = WebPush.generate_key
    puts "TT_VAPID_PUBLIC_KEY=#{key.public_key}"
    puts "TT_VAPID_PRIVATE_KEY=#{key.private_key}"
  end
end
