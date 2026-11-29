require "test_helper"

class PwaControllerTest < ActionDispatch::IntegrationTest
  test "o manifest tem o que o navegador exige para instalar" do
    get pwa_manifest_path(format: :json)

    assert_response :success
    manifest = response.parsed_body
    assert_equal root_path, manifest["start_url"]
    assert_equal "standalone", manifest["display"]

    sizes = manifest["icons"].group_by { |icon| icon["purpose"] || "any" }.transform_values { |icons| icons.pluck("sizes") }
    assert_includes sizes["any"], "192x192"
    assert_includes sizes["any"], "512x512"
    assert_includes sizes["maskable"], "512x512"
    assert_equal [ job_postings_path, new_job_posting_path ], manifest["shortcuts"].pluck("url")
  end

  test "os ícones citados no manifest existem em public" do
    get pwa_manifest_path(format: :json)

    icons = response.parsed_body["icons"] + response.parsed_body["shortcuts"].flat_map { |shortcut| shortcut["icons"] }
    icons.pluck("src").uniq.each do |src|
      assert Rails.public_path.join(src.delete_prefix("/")).file?, "falta public#{src}"
    end
  end

  test "o service worker guarda só a página offline, que existe em public" do
    get pwa_service_worker_path(format: :js)

    assert_response :success
    assert_equal "text/javascript", response.media_type
    assert_includes response.body, "/offline.html"
    assert Rails.public_path.join("offline.html").file?
  end
end
