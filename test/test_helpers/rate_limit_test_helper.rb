# Em test o cache é :null_store, cujo increment devolve nil, e o rate_limit nunca
# dispara. Dentro do bloco, a contagem vai para um MemoryStore.
module RateLimitTestHelper
  def with_rate_limit_counting
    counter = ActiveSupport::Cache::MemoryStore.new
    store = ActionController::Base.cache_store
    store.define_singleton_method(:increment) { |*args, **options| counter.increment(*args, **options) }
    yield
  ensure
    store.singleton_class.remove_method(:increment)
  end
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include RateLimitTestHelper
end
