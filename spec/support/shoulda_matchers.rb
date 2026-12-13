# Enables one-liners like `it { is_expected.to belong_to(:client) }`.
Shoulda::Matchers.configure do |config|
  config.integrate do |with|
    with.test_framework :rspec
    with.library :rails
  end
end
