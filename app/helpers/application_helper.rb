module ApplicationHelper
  def google_login_enabled?
    GoogleLogin.enabled
  end

  # `icon:` aceita o nome ou { name:, style: :fill }, como no ui.button.
  def nav_link(label, path, icon: nil, **html_options)
    current = current_page?(path)
    icon_html = icon.is_a?(Hash) ? ui.icon(icon[:name], style: icon.fetch(:style, :outline)) : (ui.icon(icon) if icon)
    link_to path, class: token_list(html_options.delete(:class), active: current),
                  aria: { current: ("page" if current) }, **html_options do
      safe_join([ icon_html, tag.span(label) ].compact)
    end
  end
end
