class Admin::UsersController < Admin::BaseController
  def index
    @users = User.recent.includes(:locality).limit(LIST_LIMIT)
    @users = @users.search(params[:q]) if params[:q].present?
  end
end
