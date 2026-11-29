---
type: Guide
title: Gerar as imagens da marca com bin/marca
description: Script que monta os logos, ícones, favicon e imagem de compartilhamento a partir das bases em design/marca/ (símbolo e textos em contorno), usando Inkscape e ImageMagick.
resource: ../../bin/marca
tags: [dev, marca]
generated:
  by: claude-code/claude-opus-5-5
  at: 2026-11-29T21:00:00Z
sources:
  - resource: ../../bin/marca
  - resource: ../../design/marca/simbolo.svg
  - resource: ../../design/marca/palavras.svg
---

# Visão geral

Nenhuma imagem da marca em `app/assets/images/brand/` ou `public/` é editada à mão: todas saem de `bin/marca`, a partir de duas bases em `design/marca/`. Para mudar o desenho, edite a base (no Inkscape, por exemplo) e rode o script. Qual arquivo usar em cada lugar está no [guia da marca](../guia-da-marca.md); como o app troca o logo conforme o tema, em [frontend](../infraestrutura/frontend.md#marca).

```sh
bin/marca                      # sobrescreve as imagens do app
bin/marca --destino tmp/marca  # gera em outra pasta, com a mesma estrutura, para comparar antes
```

Precisa de Inkscape (no `PATH` ou como flatpak `org.inkscape.Inkscape`) e do `magick` (ImageMagick). A saída é determinística: rodar duas vezes sem mudar as bases gera os mesmos bytes.

# Bases

| Arquivo | Peças (`id`) | Cor na base |
|---|---|---|
| `design/marca/simbolo.svg` | `barra` e `haste` (o corpo do T), `faisca`, `circulo` e `raios` (o destaque) | azul no corpo, rosa no destaque |
| `design/marca/palavras.svg` | `t` (o "T" da fonte), `rampa`, `tudo` e `slogan` ("vagas e carreiras") | azul, rosa em `tudo` |

As cores da base servem só para visualizar: o script troca a cor de cada peça pela do esquema (normal, `-negativo`, `-mono`, `-mono-branco`). Os textos estão em contorno (Inter Display Bold), então o script não depende da fonte.

Ao editar no Inkscape, mantenha os `id`. Grupos, camadas, `transform`, cor em `style` e os atributos `inkscape:`/`sodipodi:` são aceitos: o script tira o que é do editor e mantém os `transform` acima de cada peça. Faltando um `id`, ele para com erro.

# Como os layouts são montados

As posições saem das caixas que o `inkscape --query-all` devolve para cada `id`, não de coordenadas fixas:

- **Horizontal** (com e sem slogan): o símbolo faz o papel do "T" de "Trampa". O topo da `barra` vai para o topo do `t` (altura das maiúsculas), o pé da `haste` para a linha de base, e a `barra` alinha à esquerda do `t`. O `t` em si não aparece.
- **Vertical**: símbolo grande em cima e "Trampa" (`t` + `rampa`) / "Tudo" empilhados, centrados no eixo da haste. O eixo é medido renderizando a `haste` e lendo a largura perto do pé, porque a caixa dela inclui a curva que sobe para a faísca. As proporções (`VERTICAL_SYMBOL_T`, `VERTICAL_LINE`) são em alturas de maiúscula.
- **Ícones** (`ICONS`): altura do símbolo em fração do lado de 512 e raio do canto; o símbolo fica um pouco à esquerda do centro da caixa, porque os raios pesam pouco no olho.
- **Compartilhamento**: a horizontal com slogan, negativo, centrada em 1200x630.

Os PNGs (`icon.png` e `icon-maskable.png` em 512 e em 192 px, `apple-touch-icon.png`, `trampatudo-compartilhamento.png`, `trampatudo-horizontal-email.png`, sobre a placa clara, e `trampatudo-horizontal-negativo-email.png`, com 88 px de altura e respiro de `EMAIL_LOGO_PAD` em volta, para o topo dos e-mails) são exportados pelo Inkscape; o `favicon.ico` junta 48, 32 e 16 px com o ImageMagick; `public/icon.svg` é cópia de `trampatudo-favicon.svg`.

# Armadilhas

- O Inkscape do flatpak não enxerga o `/tmp` do sistema: os arquivos de trabalho ficam em `tmp/marca-trabalho/` (apagado no fim).
- O `--query-all` devolve as caixas relativas à origem do `viewBox` e já com a espessura do traço (os `raios` são traço); o script soma a origem de volta.
- Mudou o símbolo de tamanho na base? Os layouts se ajustam pelas caixas, mas a margem dos SVGs do símbolo é de 1 unidade da base.
