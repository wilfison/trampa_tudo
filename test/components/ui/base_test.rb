require "test_helper"

class Ui::BaseTest < ComponentTestCase
  # Componente mínimo para exercitar a base: bloco com slot de rodapé.
  class Probe < Ui::Base
    slot :footer

    def initialize(view, title:, **html_options)
      super(view)
      @title = title
      @html_options = html_options
    end

    def call
      tag.div(**html_attributes("probe", @html_options, data: { role: "probe", kind: "base" })) do
        safe_join([ tag.h2(@title), tag.div(content, class: "body"),
                    (tag.div(slot_content(:footer), class: "foot") if footer?) ].compact)
      end
    end
  end

  class Enum < Ui::Base
    def initialize(view, variant:)
      super(view)
      @variant = fetch_option(:variant, variant, %i[a b])
    end

    def call = tag.span(@variant)
  end

  def probe(title: "T", **, &)
    Probe.new(self, title: title, **).render(&)
  end

  test "junta a classe do componente com a do chamador, sem repetir" do
    assert_includes probe(class: [ "mb-3", "probe", nil ]), 'class="probe mb-3"'
  end

  test "aceita classe em String" do
    assert_includes probe(class: "mb-3 shadow"), 'class="probe mb-3 shadow"'
  end

  test "mescla o data do chamador, que vence em chave igual" do
    render_ui probe(data: { kind: "chamador", controller: "x" })

    assert_dom 'div[data-role="probe"][data-kind="chamador"][data-controller="x"]'
  end

  test "deixa o chamador trocar um data com hífen do componente" do
    klass = Class.new(Ui::Base) do
      def initialize(view, **html_options)
        super(view)
        @html_options = html_options
      end

      def call = tag.div(**html_attributes("x", @html_options, data: { bs_target: "#modal" }))
    end
    html = klass.new(self, data: { "bs-target" => "#outro" }).render

    assert_equal 1, html.scan("data-bs-target").size
    assert_includes html, 'data-bs-target="#outro"'
  end

  test "escapa o texto do argumento" do
    assert_includes probe(title: "<b>x</b>"), "<h2>&lt;b&gt;x&lt;/b&gt;</h2>"
  end

  test "usa o retorno do bloco como corpo, escapado" do
    assert_includes probe { "<i>corpo</i>" }, '<div class="body">&lt;i&gt;corpo&lt;/i&gt;</div>'
  end

  test "guarda o slot preenchido e o deixa fora do corpo" do
    render_ui(probe do |c|
      c.footer { "rodapé" }
      "corpo"
    end)

    assert_dom ".foot", text: "rodapé"
    assert_dom ".body", text: "corpo"
  end

  test "aceita o conteúdo do slot como argumento" do
    render_ui probe { |c| c.footer("rodapé") }

    assert_dom ".foot", text: "rodapé"
  end

  test "não gera nada do slot vazio" do
    render_ui probe { "corpo" }

    assert_dom ".foot", count: 0
  end

  test "num template HAML, o slot chamado com - vai só para o lugar dele" do
    render_ui render(inline: <<~HAML, type: :haml)
      = Ui::BaseTest::Probe.new(self, title: "T").render do |c|
        - c.footer do
          %small rodapé
        %p corpo
      %span depois
    HAML

    assert_dom "small", count: 1
    assert_dom ".foot small"
    assert_dom ".body p", text: "corpo"
    assert_dom "span", text: "depois"
  end

  test "opção enumerada aceita String e Symbol" do
    assert_equal "<span>a</span>", Enum.new(self, variant: "a").render
  end

  test "opção enumerada inválida levanta ArgumentError com os valores aceitos" do
    error = assert_raises(ArgumentError) { Enum.new(self, variant: :c) }

    assert_equal "variant inválido: :c (aceitos: :a, :b)", error.message
  end
end
