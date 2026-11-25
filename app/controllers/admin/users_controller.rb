class Admin::UsersController < Admin::BaseController
  def index
    users = User.recent.includes(:locality)
    users = users.search(params[:q]) if params[:q].present?
    @pagy, @users = pagy(users)
  end
end
