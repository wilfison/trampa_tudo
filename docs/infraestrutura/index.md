# Infraestrutura

Configuração, banco, e-mail, assets e deploy.

* [Configuração e variáveis de ambiente](configuracao.md) - Variáveis TT_* lidas do .env (dotenv) ou das credentials pelo helper AppConfig, por ambiente.
* [Banco de dados](banco-de-dados.md) - PostgreSQL em container Docker, com bancos separados para Solid Queue, Solid Cable e Solid Cache conforme o ambiente.
* [Envio de e-mail](e-mail.md) - Mailers do app, entrega com deliver_later pelo Solid Queue e captura no MailHog em development.
* [Frontend e assets](frontend.md) - Templates HAML, Bootstrap 5 com Bootstrap Icons, Turbo e Stimulus, compilados por esbuild, sass e postcss e servidos pelo Propshaft.
* [Deploy (Kamal)](deploy.md) - Configuração de deploy com Kamal que veio do Rails 8; ainda com valores de exemplo e sem produção no ar.
