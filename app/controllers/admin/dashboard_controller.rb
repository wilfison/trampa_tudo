class Admin::DashboardController < Admin::BaseController
  def show
    @dashboard = Admin::Dashboard.new
  end
end
