ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module EnvStubHelper
  def with_env(key, value)
    original = ENV[key]
    ENV[key] = value
    begin
      yield
    ensure
      original ? ENV[key] = original : ENV.delete(key)
    end
  end
end

module ActiveSupport
  class TestCase
    include EnvStubHelper

    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end
