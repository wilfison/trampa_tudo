# Be sure to restart your server when you modify this file.

# Só o que o próprio app serve. data: em img-src é dos ícones SVG embutidos no CSS do Bootstrap.
# Sem form-action: o contato com o candidato é um POST que redireciona para tel: ou wa.me, e o
# Chrome aplica form-action também ao destino do redirect.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src     :self
    policy.font_src        :self
    policy.img_src         :self, :data
    policy.object_src      :none
    policy.script_src      :self
    policy.style_src       :self
    policy.base_uri        :self
    policy.frame_ancestors :self
  end

  # Nonce por sessão, não por pedido: no Turbo Drive vale a política da primeira página, e um
  # nonce novo a cada pedido bloquearia o script inline das seguintes. Guardado na sessão porque
  # o session.id do gerador do Rails vem vazio para quem ainda não tem cookie.
  config.content_security_policy_nonce_generator = ->(request) { request.session[:csp_nonce] ||= SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[ script-src style-src ]
end
