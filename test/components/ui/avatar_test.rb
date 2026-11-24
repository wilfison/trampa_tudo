require "test_helper"

class Ui::AvatarTest < ComponentTestCase
  def avatar_classes(...)
    Nokogiri::HTML.fragment(ui.avatar(...)).at_css(".avatar")[:class]
  end

  test "desenha o círculo com as iniciais e o nome para leitor de tela" do
    render_ui ui.avatar("Maria Souza")

    assert_dom 'span.avatar.avatar-md[role="img"][aria-label="Maria Souza"]', text: "MS"
  end

  test "usa a primeira letra do primeiro e do último nome" do
    render_ui ui.avatar("João da Silva Ávila")

    assert_dom ".avatar", text: "JÁ"
  end

  test "usa uma letra só para nome de uma palavra" do
    render_ui ui.avatar("maria")

    assert_dom ".avatar", text: "M"
  end

  test "ignora pontuação solta no nome" do
    render_ui ui.avatar("Água & Cia")

    assert_dom ".avatar", text: "ÁC"
  end

  test "tira as iniciais só do que vem antes do @ quando recebe um e-mail" do
    render_ui ui.avatar("joao.silva@exemplo.com")

    assert_dom ".avatar", text: "JS"
  end

  test "mostra o ícone de usuário quando não há nome" do
    render_ui ui.avatar(nil)

    assert_dom "span.avatar i.bi-person"
    assert_dom '.avatar[role="img"]', count: 0
  end

  test "aceita todos os tamanhos" do
    %i[xs sm md lg xl].each do |size|
      assert_includes avatar_classes("Ana", size: size), "avatar-#{size}"
    end
  end

  test "sem seed usa a cor padrão" do
    assert_includes avatar_classes("Ana"), "text-bg-primary"
  end

  test "percorre as 12 cores, e seeds seguidos nunca repetem o tom" do
    classes = (0...12).map { |seed| avatar_classes("Ana", seed: seed) }
    tons = classes.map { |classe| classe[/(?:primary|secondary|success|danger|warning|info)/] }

    assert_equal 12, classes.uniq.size
    assert(tons.each_cons(2).all? { |a, b| a != b })
  end

  test "volta ao início depois da última cor" do
    assert_equal ui.avatar("Ana", seed: 0), ui.avatar("Ana", seed: 12)
  end

  test "soma classes e atributos extras" do
    render_ui ui.avatar("Ana", size: "lg", class: "me-2", title: "Ana")

    assert_dom '.avatar.avatar-lg.me-2[title="Ana"]'
  end

  test "escapa o nome" do
    assert_includes ui.avatar("<b>x</b>"), 'aria-label="&lt;b&gt;x&lt;/b&gt;"'
  end

  test "recusa tamanho desconhecido" do
    assert_raises(ArgumentError, match: /size inválido: :gigante/) { ui.avatar("Ana", size: :gigante) }
  end
end
