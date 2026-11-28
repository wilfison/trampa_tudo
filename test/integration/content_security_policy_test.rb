require "test_helper"

class ContentSecurityPolicyTest < ActionDispatch::IntegrationTest
  test "a página sai com a política e o script inline leva o nonce" do
    get root_path

    policy = response.headers["Content-Security-Policy"]
    assert_includes policy, "default-src 'self'"
    assert_includes policy, "object-src 'none'"
    assert_no_match(/unsafe-inline|unsafe-eval/, policy)

    nonce = policy[/script-src 'self' 'nonce-([^']+)'/, 1]
    assert nonce.present?
    assert_select "head script[nonce='#{nonce}']", text: /data-bs-theme/
    assert_select "script:not([src]):not([nonce]):not([type='application/ld+json'])", count: 0

    get terms_path

    assert_includes response.headers["Content-Security-Policy"], "'nonce-#{nonce}'", "o nonce muda entre páginas"
  end
end
