---
type: Convention
title: Guia da marca
description: Como usar a marca Trampa Tudo, com as versões do logo e quando usar cada uma, cores, variações por fundo, tamanhos mínimos, respiro, texto alternativo, onde cada arquivo aparece no app e o que evitar.
resource: ../app/assets/images/brand/
tags: [marca, frontend]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T21:00:00Z
sources:
  - resource: ../app/assets/images/brand/
  - resource: ../design/marca/
  - resource: ../app/views/layouts/_header.html.haml
  - resource: ../app/views/layouts/application.html.haml
  - resource: ../app/views/layouts/_head.html.haml
  - resource: ../app/views/pwa/manifest.json.erb
  - resource: ../app/views/layouts/mailer.html.haml
---

# A marca

A marca é o **símbolo** (um T com uma faísca: a barra e a haste formam o T, e a faísca com os raios marca o "trampo") e o **nome** "Trampa Tudo", que pode vir com o slogan **"vagas e carreiras"**.

- **Nome:** sempre "Trampa Tudo", em duas palavras e com as iniciais maiúsculas. Não use "TrampaTudo", "trampa tudo" nem "TRAMPA TUDO" em texto corrido. `TrampaTudo` (módulo Ruby) e `trampatudo` (arquivos, domínio) são nomes técnicos e não aparecem para o usuário.
- **Slogan:** "vagas e carreiras", em minúsculas.
- **No logo**, o símbolo faz o papel do "T" de "Trampa". "Trampa" vai na cor principal e "Tudo" no rosa.

Todas as imagens são geradas por [bin/marca](desenvolvimento/marca.md) a partir das bases em `design/marca/`. Para mudar o desenho, edite a base e rode o script. Nunca edite os arquivos gerados.

# Versões

| Versão | Arquivo | Quando usar |
|---|---|---|
| Horizontal | `trampatudo-horizontal.svg` | Padrão. Topo do site e do admin, cabeçalho de documento, qualquer faixa mais larga que alta |
| Horizontal com slogan | `trampatudo-horizontal-slogan.svg` | Quando a marca se apresenta para quem não conhece: materiais de divulgação, apresentação, imagem de compartilhamento |
| Vertical | `trampatudo-vertical.svg` | Espaço quadrado ou estreito: tela de login em destaque, cartaz, capa, perfil em rede social |
| Símbolo | `trampatudo-simbolo.svg` | Onde o nome já aparece ao lado ou o espaço é muito pequeno (rodapé, selo, marca d'água) |
| Ícone de app | `trampatudo-icone.svg` / `public/icon.png`, `public/icon-192.png` | Ícone do app e avatar com cantos arredondados (fundo azul, símbolo claro) |
| Ícone maskable | `trampatudo-icone-maskable.svg` / `public/icon-maskable.png`, `public/icon-maskable-192.png` | Só PWA (Android recorta a forma) e `apple-touch-icon` (o iOS arredonda os cantos sozinho) |
| Favicon | `trampatudo-favicon.svg` / `public/icon.svg`, `public/favicon.ico` | Aba do navegador. O símbolo vai quase até a borda para ainda ler em 16 px |
| Compartilhamento | `trampatudo-compartilhamento.png` | `og:image` (1200x630) de links compartilhados. Tem que ser PNG, porque as redes não aceitam SVG |
| E-mail | `trampatudo-horizontal-email.png` / `trampatudo-horizontal-negativo-email.png` | Topo dos e-mails. É a horizontal em PNG em 2x, porque cliente de e-mail não mostra SVG, com respiro em volta. A normal vem sobre uma placa `#F8FAFC` de cantos arredondados (ver abaixo); a negativo, sem placa, é a do modo escuro |

Na dúvida, use a horizontal. A vertical e a versão com slogan são para quando há espaço e a marca é o assunto. Dentro do app, onde a pessoa já sabe onde está, a horizontal sem slogan basta.

# Cores

| Cor | Hex | Papel |
|---|---|---|
| Azul | `#1A2F66` | Cor principal: corpo do símbolo, "Trampa", fundo do ícone e da imagem de compartilhamento, `theme_color` do manifest |
| Rosa | `#F43F5E` | Destaque: faísca, raios e "Tudo". É o mesmo `$danger` do tema |
| Claro | `#F8FAFC` | Símbolo dentro do ícone, `background_color` do manifest |
| Branco | `#FFFFFF` | Versões negativo e mono branco |

O roxo `$primary` (`#4f46e5`) dos botões e links é cor da interface, não da marca: não use no logo. O rosa tem contraste suficiente para o logo, que é grande, mas não para texto pequeno sobre branco.

# Variações por fundo

| Sufixo | Fundo | Cores |
|---|---|---|
| (nenhum) | Claro (branco, cinza claro) | Azul e rosa |
| `-negativo` | Escuro (o azul da marca, o fundo do modo escuro) | Branco e rosa |
| `-mono` | Claro, quando só cabe uma cor (impressão em uma cor, carimbo, selo discreto) | Tudo azul |
| `-mono-branco` | Escuro ou foto escura, quando só cabe uma cor | Tudo branco |

No app, o modo claro e o escuro trocam no navegador sem recarregar a página. Por isso todo logo vai em par, com as classes `logo-on-light` e `logo-on-dark` (ver [frontend](infraestrutura/frontend.md#marca)):

```haml
= image_tag "brand/trampatudo-horizontal.svg", alt: "Trampa Tudo", class: "site-logo logo-on-light"
= image_tag "brand/trampatudo-horizontal-negativo.svg", alt: "Trampa Tudo", class: "site-logo logo-on-dark"
```

# Onde cada arquivo aparece hoje

| Lugar | Arquivo | Tamanho |
|---|---|---|
| Topo do site (`layouts/_header`) | horizontal + horizontal-negativo | 28 px de altura no celular, 32 px do `md` para cima |
| Topo da sidebar do admin (`layouts/admin`) | horizontal + horizontal-negativo | 28 px de altura |
| Rodapé (`layouts/application`) | simbolo-mono + simbolo-mono-branco, com opacidade 0,6 e o nome em texto ao lado | 20 px de altura |
| Aba do navegador (`layouts/_head`) | `favicon.ico` (16, 32, 48 px) e `icon.svg` | — |
| Tela inicial do iPhone | `apple-touch-icon.png` (maskable, 180 px) | — |
| Manifest PWA (`pwa/manifest.json.erb`) | `icon.png`, `icon-maskable.png` (512 e 192 px), `icon.svg` | 512 e 192 px |
| Link de vaga compartilhado (`job_postings/_seo`) | `trampatudo-compartilhamento.png` | 1200x630 |
| Topo dos e-mails (`layouts/mailer`, anexo inline) | `trampatudo-horizontal-email.png` e, no modo escuro, `trampatudo-horizontal-negativo-email.png` | 44 px de altura com o respiro (o logo, cerca de 28 px) |

# Tamanho e respiro

- **Proporção:** defina só a altura (ou só a largura). Os SVGs têm o `viewBox` justo no desenho, então a outra medida se ajusta sozinha.
- **Tamanhos mínimos (altura):**
  - horizontal: 24 px;
  - horizontal com slogan: 48 px, porque abaixo disso o slogan fica ilegível;
  - vertical: 64 px;
  - símbolo: 16 px.
  Abaixo de 32 px, para o símbolo sozinho, prefira o favicon, que já vem ajustado.
- **Respiro:** deixe em volta do logo um espaço livre de pelo menos a altura da barra do T. Nada de texto, borda ou outro elemento dentro dessa área.
- **Largura no topo:** o logo horizontal é largo (cerca de 5:1). No cabeçalho de visitante no celular, mais de 28 px de altura empurra os botões para fora da tela em 375 px.

# Acessibilidade

- Logo sozinho, como no topo do site: `alt: "Trampa Tudo"`.
- Logo ao lado do nome escrito, como no rodapé: `alt: ""`, para o leitor de tela não ler o nome duas vezes.
- Logo como link para a home: o `alt` é o nome do link, então use "Trampa Tudo", e não "Logo" nem "Voltar para a home".

# O que evitar

- **Editar os arquivos gerados** em `app/assets/images/brand/` ou `public/`: a próxima execução do `bin/marca` apaga a mudança. Edite a base.
- **Esticar ou achatar**: nunca defina altura e largura que não respeitem a proporção.
- **Recolorir**, por exemplo trocar o rosa por outra cor, usar o roxo da interface ou aplicar degradê. Use só as quatro variações.
- **Usar a versão errada para o fundo**: a normal sobre fundo escuro some (o azul não aparece), e a negativo sobre fundo claro também.
- **Pôr sobre foto ou fundo poluído** sem uma área lisa por trás. Se não houver jeito, use a mono branca sobre a parte escura da foto.
- **Separar ou rearranjar as peças**: mudar a faísca de lugar, girar o símbolo, trocar a ordem das palavras, montar o logo com o "T" da fonte ao lado do símbolo grande.
- **Escrever o logo em texto**, com "Trampa Tudo" em HTML e a fonte do sistema no lugar da imagem. No texto corrido, o nome é texto normal. Na posição de logo, é a imagem.
- **Aplicar efeitos**: sombra, contorno, brilho, 3D, transparência sobre o desenho. A exceção é o rodapé, onde o símbolo mono com opacidade é discreto de propósito.
- **Usar SVG em e-mail**: muitos clientes de e-mail não mostram SVG. Logo em e-mail usa os PNGs `trampatudo-horizontal-email.png` e `-negativo-email.png`, anexados inline ([e-mail](infraestrutura/e-mail.md#layout-e-componentes)). A placa clara atrás do logo de e-mail não é contorno nem efeito: é um fundo liso da cor do e-mail, que some no modo claro e mantém o logo legível quando o Gmail ou o Outlook escurecem o fundo sem trocar a imagem ([modo escuro](infraestrutura/e-mail.md#modo-escuro)).
- **Usar o ícone (quadrado azul) como logo** em página ou documento: ele existe para ícone de app e avatar. Dentro de página, use a horizontal ou o símbolo.
