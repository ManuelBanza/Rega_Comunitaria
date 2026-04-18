class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    # Simple dashboard - just show that user is logged in
  end
end
