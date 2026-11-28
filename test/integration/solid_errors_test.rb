require "test_helper"

class SolidErrorsTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  test "o banco tem as tabelas que a gem usa" do
    assert SolidErrors.migrated?
  end

  test "a tela de erros é 404 para quem não é admin" do
    get solid_errors.root_path
    assert_response :not_found

    sign_in_as users(:maria)
    get solid_errors.root_path
    assert_response :not_found
  end

  test "o admin vê os erros, e a tela leva o nonce da CSP" do
    Rails.error.report(RuntimeError.new("falhou ao enviar"), handled: false)
    sign_in_as users(:carla)

    get solid_errors.root_path

    assert_response :success
    assert_includes response.body, "falhou ao enviar"
    assert_not_includes response.body, "Translation missing"
    nonce = response.headers["Content-Security-Policy"][/script-src 'self' 'nonce-([^']+)'/, 1]
    assert_select "style[nonce='#{nonce}']"
    assert_select "script[nonce='#{nonce}']"
    assert_select "script:not([nonce])", count: 0
  end

  test "erro repetido vira uma ocorrência a mais do mesmo erro" do
    assert_difference -> { SolidErrors::Error.count } => 1, -> { SolidErrors::Occurrence.count } => 2 do
      2.times { Rails.error.report(RuntimeError.new("falhou ao enviar"), handled: false) }
    end
  end

  class FailingJob < ApplicationJob
    def perform = raise("o job falhou")
  end

  test "erro de job também é gravado" do
    assert_difference -> { SolidErrors::Error.where(message: "o job falhou").count } => 1 do
      # Em test, o erro de job não tratado chega embrulhado pelo Minitest.
      assert_raises(Minitest::UnexpectedError) { perform_enqueued_jobs { FailingJob.perform_later } }
    end
    assert_equal "SolidErrorsTest::FailingJob", SolidErrors::Occurrence.last.context["job"]
  end

  test "a faxina apaga só o erro resolvido há mais de 30 dias" do
    %w[ antigo recente aberto ].each { |message| Rails.error.report(RuntimeError.new(message), handled: false) }
    old, recent, open = %w[ antigo recente aberto ].map { |message| SolidErrors::Error.find_by!(message:) }
    [ old, recent ].each { |error| error.update!(resolved_at: Time.current) }
    [ old, open ].each { |error| error.occurrences.update_all(created_at: 31.days.ago) }

    ClearResolvedErrorsJob.perform_now

    assert_not SolidErrors::Error.exists?(old.id)
    assert SolidErrors::Error.exists?(recent.id)
    assert SolidErrors::Error.exists?(open.id)
    assert_equal 1, open.occurrences.count
  end

  test "404 não é gravado" do
    assert_no_difference -> { SolidErrors::Error.count } do
      Rails.error.report(ActiveRecord::RecordNotFound.new("sumiu"), handled: false)
    end
  end

  test "a sidebar do admin mostra os erros abertos" do
    Rails.error.report(RuntimeError.new("falhou ao enviar"), handled: false)
    sign_in_as users(:carla)
    # Antes do pedido: depois dele, o proxy de rotas da engine quebra no teste de integração.
    errors_path = solid_errors.root_path

    get admin_root_path

    assert_select "a.admin-sidebar-link[href=?] .badge", errors_path, text: "1"
  end
end
