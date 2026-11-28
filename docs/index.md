---
okf_version: "0.2"
---

# Trampa Tudo

App Rails 8.1 onde as pessoas postam vagas de emprego e se candidatam às vagas de outras, com layout simples no estilo fórum, para o município de Prainha/PA. Esta pasta documenta só o que já existe no código; o que ainda vai ser feito está no plano.

* [Plano de desenvolvimento](plano.md) - Ideia inicial, decisões e etapas planejadas do Trampa Tudo; é um guia, não uma especificação, e qualquer decisão pode mudar antes da implementação.
* [Guia da marca](guia-da-marca.md) - Como usar a marca Trampa Tudo: as versões do logo e quando usar cada uma, cores, variações por fundo, tamanhos mínimos, respiro, texto alternativo e o que evitar.
* [Componentes de UI (ui.*)](componentes-ui.md) - Regras, catálogo e passo a passo para criar os componentes Ruby chamados pelo helper ui nas views.

# Áreas

* [Domínio](dominio/) - Os models do app (localização, usuário, vaga, candidatura) e as regras que vivem neles.
* [Funcionalidades](funcionalidades/) - Rotas, autenticação, verificação de e-mail, gate de perfil completo, limites de uso, LGPD e admin.
* [Infraestrutura](infraestrutura/) - Configuração, banco, e-mail, frontend e deploy.
* [Desenvolvimento](desenvolvimento/) - Ambiente local, dev-browser, testes, lint, CI e git hooks.
