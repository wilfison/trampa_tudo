require_relative "boot"
require_relative "app_config"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module TrampaTudo
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    config.time_zone = "Brasilia"
    config.i18n.default_locale = :"pt-BR"
    config.i18n.available_locales = [ :"pt-BR" ]
    # config.eager_load_paths << Rails.root.join("extras")

    # Tela do solid_errors em /admin/erros. Herdar do Admin::BaseController é o que a protege:
    # sem isso (e sem senha de Basic Auth) a gem deixa a tela aberta.
    config.solid_errors.base_controller_class = "Admin::BaseController"
    # A gem apaga só as ocorrências de erros já resolvidos.
    config.solid_errors.destroy_after = 30.days
  end
end
