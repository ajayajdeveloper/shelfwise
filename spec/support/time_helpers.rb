# travel_to / freeze_time: fake the clock in specs.
RSpec.configure do |config|
  config.include ActiveSupport::Testing::TimeHelpers
end
