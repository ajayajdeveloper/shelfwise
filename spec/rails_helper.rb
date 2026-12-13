require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?
require "rspec/rails"
require "webmock/rspec"

# Load every file in spec/support (shared helpers, matchers config).
Rails.root.glob("spec/support/**/*.rb").sort_by(&:to_s).each { |support_file| require support_file }

# Fail fast if db/schema.rb has migrations the test DB hasn't applied.
begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => error
  abort error.to_s.strip
end

# Tests must never call the real internet. Localhost stays allowed for Postgres/Redis.
WebMock.disable_net_connect!(allow_localhost: true)

RSpec.configure do |config|
  # Each example runs inside a DB transaction that is rolled back afterwards,
  # so tests don't leak rows into each other.
  config.use_transactional_fixtures = true

  # Lets specs write `create(:client)` instead of `FactoryBot.create(:client)`.
  config.include FactoryBot::Syntax::Methods

  # Infer spec type from folder: spec/requests => type: :request, etc.
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!
end
