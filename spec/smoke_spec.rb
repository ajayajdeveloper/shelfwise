require "rails_helper"

# Proves the test stack is wired up: Rails boots and the test DB is reachable.
RSpec.describe "Test environment" do
  it "connects to PostgreSQL 16" do
    server_version = ActiveRecord::Base.connection.select_value("SHOW server_version")

    expect(server_version).to start_with("16")
  end
end
