# Estilos do e-mail, num lugar só. Vão inline (style=) porque cliente de e-mail
# ignora boa parte do <style>; as cores seguem o guia da marca e o offline.html.
#
# Modo escuro: cada elemento leva também a classe mail-<nome>, e MAIL_DARK_STYLES
# vira CSS com !important (para vencer o inline) em mail_dark_css. Só vale nos
# clientes que leem prefers-color-scheme (Apple Mail, iOS) e no Outlook.com; o
# Gmail e o Outlook do Windows escurecem o e-mail por conta própria.
module MailerHelper
  MAIL_FONT = 'ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, Roboto, "Segoe UI", ' \
              '"Helvetica Neue", Arial, sans-serif'.freeze
  MAIL_MONO = 'ui-monospace, SFMono-Regular, Menlo, Consolas, "Liberation Mono", monospace'.freeze

  MAIL_STYLES = {
    body: "margin: 0; padding: 0; background-color: #F8FAFC;",
    preheader: "display: none; max-height: 0; overflow: hidden; mso-hide: all;",
    page: "background-color: #F8FAFC; padding: 32px 12px;",
    container: "width: 600px; max-width: 600px;",
    logo_cell: "padding: 0 0 12px;",
    logo: "display: block;",
    logo_dark: "display: none; mso-hide: all; max-height: 0; overflow: hidden;",
    card: "background-color: #FFFFFF; border: 1px solid #E2E8F0; border-radius: 12px; padding: 32px; " \
          "color: #1E293B; font-family: #{MAIL_FONT}; font-size: 16px; line-height: 1.6;",
    footer: "padding: 24px 16px 0; color: #64748B; font-family: #{MAIL_FONT}; font-size: 13px; line-height: 1.5;",
    footer_line: "margin: 0 0 4px;",
    footer_note: "margin: 0;",
    footer_link: "color: #64748B; text-decoration: underline;",
    brand: "color: #1A2F66;",
    heading: "margin: 0 0 16px; color: #1A2F66; font-family: #{MAIL_FONT}; font-size: 22px; " \
             "line-height: 1.3; font-weight: 700;",
    paragraph: "margin: 0 0 16px;",
    paragraph_muted: "margin: 0 0 16px; color: #64748B; font-size: 14px; line-height: 1.5;",
    button_wrap: "margin: 8px 0 24px;",
    button_cell: "border-radius: 8px; background-color: #1A2F66;",
    button: "display: inline-block; padding: 12px 24px; border-radius: 8px; background-color: #1A2F66; " \
            "color: #FFFFFF; font-family: #{MAIL_FONT}; font-size: 16px; font-weight: 600; " \
            "line-height: 1.2; text-decoration: none;",
    button_fallback: "margin: 0 0 16px; color: #64748B; font-size: 13px; line-height: 1.5;",
    link: "color: #1A2F66; text-decoration: underline;",
    long_link: "color: #1A2F66; text-decoration: underline; word-break: break-all;",
    code_wrap: "margin: 8px 0 24px;",
    code: "padding: 16px 24px; border-radius: 8px; background-color: #F1F5F9; color: #1A2F66; " \
          "font-family: #{MAIL_MONO}; font-size: 32px; font-weight: 700; letter-spacing: 8px; line-height: 1;",
    notice_info: "margin: 0 0 16px; padding: 12px 16px; border-left: 4px solid #1A2F66; " \
                 "border-radius: 4px; background-color: #F1F5F9; font-size: 15px; line-height: 1.5;",
    notice_warning: "margin: 0 0 16px; padding: 12px 16px; border-left: 4px solid #D97706; " \
                    "border-radius: 4px; background-color: #FFFBEB; font-size: 15px; line-height: 1.5;",
    divider: "height: 1px; margin: 24px 0; border: 0; background-color: #E2E8F0; font-size: 0; line-height: 0;"
  }.freeze

  # Os cinzas do modo escuro do app (parts/_theme). O botão inverte, como no offline.html.
  MAIL_DARK_STYLES = {
    body: { "background-color" => "#121212" },
    page: { "background-color" => "#121212" },
    logo: { "display" => "none" },
    logo_dark: { "display" => "block", "max-height" => "none" },
    card: { "background-color" => "#1C1C1C", "border-color" => "#333333", "color" => "#E5E5E5" },
    footer: { "color" => "#A3A3A3" },
    footer_link: { "color" => "#A3A3A3" },
    brand: { "color" => "#FAFAFA" },
    heading: { "color" => "#FAFAFA" },
    paragraph_muted: { "color" => "#A3A3A3" },
    button_cell: { "background-color" => "#F8FAFC" },
    button: { "background-color" => "#F8FAFC", "color" => "#1A2F66" },
    button_fallback: { "color" => "#A3A3A3" },
    link: { "color" => "#A5B4FC" },
    long_link: { "color" => "#A5B4FC" },
    code: { "background-color" => "#2A2A2A", "color" => "#FAFAFA" },
    notice_info: { "background-color" => "#222222", "border-left-color" => "#A5B4FC" },
    notice_warning: { "background-color" => "#2A2110", "border-left-color" => "#F59E0B" },
    divider: { "background-color" => "#333333" }
  }.freeze

  # Classe (para o modo escuro) e estilo inline de um elemento do e-mail:
  #   %td{ **mail_attrs(:card) }
  def mail_attrs(name, style: nil)
    { class: mail_class(name), style: [ MAIL_STYLES.fetch(name), style ].compact.join(" ") }
  end

  # O Outlook.com não lê prefers-color-scheme: no modo escuro dele, ele marca os
  # elementos que recoloriu com data-ogsc, e o seletor com esse atributo vale lá.
  def mail_dark_css
    rules = lambda do |prefix|
      MAIL_DARK_STYLES.map do |name, declarations|
        "#{prefix}.#{mail_class(name)} { #{declarations.map { |prop, value| "#{prop}: #{value} !important;" }.join(' ')} }"
      end
    end

    [ "@media (prefers-color-scheme: dark) {", *rules.call(""), "}", *rules.call("[data-ogsc] ") ].join("\n")
  end

  # Logo anexado inline pelo ApplicationMailer ("logo.png" ou "logo-escuro.png").
  def mail_logo(attachment)
    width, height = ApplicationMailer::LOGO_SIZE
    image_tag attachments[attachment].url, alt: "Trampa Tudo", width:, height:,
                                           style: "display: block; border: 0; width: #{width}px; height: #{height}px;"
  end

  # Link no meio do texto. Helper, e não partial: o partial deixa uma quebra de
  # linha que vira espaço antes da pontuação que o segue.
  def mail_link(label, url)
    link_to label, url, **mail_attrs(:link)
  end

  # Tabela de layout: o Outlook só respeita largura e espaçamento em tabela.
  def mail_table(**attributes, &)
    tag.table(role: "presentation", cellpadding: 0, cellspacing: 0, border: 0, **attributes, &)
  end

  private
    def mail_class(name) = "mail-#{name.to_s.dasherize}"
end
