require "test_helper"

# Pagy::Request vem junto com o Pagy::Method (autoload).
Pagy::Method

class Ui::PaginationTest < ComponentTestCase
  def build_pagy(count:, page: 1, params: {})
    params = params.merge("page" => page.to_s)
    request = Pagy::Request.new(request: { base_url: "http://example.com", path: "/vagas", params: })
    Pagy::Offset.new(count:, page:, limit: 20, request:)
  end

  test "com uma página só não desenha nada" do
    assert_nil ui.pagination(build_pagy(count: 20))
  end

  test "desenha a nav do Bootstrap com a página atual marcada" do
    render_ui ui.pagination(build_pagy(count: 45, page: 2))

    assert_dom 'nav[aria-label="Paginação"] ul.pagination.justify-content-center'
    assert_dom "li.page-item.active a[aria-current=page]", text: "2"
    assert_dom 'li.page-item a[href="/vagas?page=3"]', text: "3"
    assert_dom 'li.next a[aria-label="Próxima página"][href="/vagas?page=3"]'
    assert_dom 'li.previous a[aria-label="Página anterior"][href="/vagas?page=1"]'
  end

  test "na primeira página o link de anterior fica desativado" do
    render_ui ui.pagination(build_pagy(count: 45))

    assert_dom "li.previous.disabled a:not([href])"
  end

  test "mantém os outros parâmetros da query" do
    render_ui ui.pagination(build_pagy(count: 45, params: { "q" => "maria" }))

    assert_dom 'a[href="/vagas?q=maria&page=2"]', text: "2"
  end
end
