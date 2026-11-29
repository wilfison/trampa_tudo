ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# O push só liga com as chaves VAPID. Sem elas no .env (no CI, por exemplo), um par
# gerado agora, antes do fork dos workers, para todos usarem o mesmo.
if ENV["TT_VAPID_PUBLIC_KEY"].blank? || ENV["TT_VAPID_PRIVATE_KEY"].blank?
  vapid_key = WebPush.generate_key
  ENV["TT_VAPID_PUBLIC_KEY"] = vapid_key.public_key
  ENV["TT_VAPID_PRIVATE_KEY"] = vapid_key.private_key
end
require_relative "test_helpers/session_test_helper"
require_relative "test_helpers/rate_limit_test_helper"
require_relative "test_helpers/bulk_records_test_helper"
require_relative "test_helpers/google_login_test_helper"
require_relative "test_helpers/push_test_helper"
require_relative "components/component_test_case"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end
