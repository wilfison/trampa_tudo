# Desenvolvimento

Como rodar, verificar, testar e entregar código.

* [Ambiente local](ambiente-local.md) - Como preparar e rodar o app em development, as rake tasks de dev e as armadilhas do zsh.
* [Verificação de tela com bin/dev-browser](dev-browser.md) - Script que sobe o servidor, cria usuário de dev, loga no playwright-cli, tira screenshot, lê o MailHog e mostra avisos do Bullet.
* [Testes](testes.md) - Minitest com fixtures, bin/suite para rodar com saída curta, testes de sistema no Chrome headless e os helpers de sessão, rate limit e Bullet.
* [Lint, CI e git hooks](qualidade.md) - Linters do Ruby, HAML, JS e SCSS, a pipeline local bin/ci, o workflow do GitHub e os git hooks do Overcommit.
* [Gerar as imagens da marca com bin/marca](marca.md) - Script que monta os logos, ícones, favicon e imagem de compartilhamento a partir das bases em design/marca/, usando Inkscape e ImageMagick.
