# Both the web process (which enqueues jobs) and the Sidekiq process (which runs them)
# load this file, so they agree on which Redis to use.
redis_settings = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }

Sidekiq.configure_server do |config|
  config.redis = redis_settings
end

Sidekiq.configure_client do |config|
  config.redis = redis_settings
end
