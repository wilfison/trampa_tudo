class Admin::UsersController < Admin::BaseController
  STATES = { "active" => :active, "suspended" => :suspended, "admin" => :admins }.freeze

  def index
    users = User.recent.includes(:locality)
    users = users.search(params[:q]) if params[:q].present?
    @state = params[:state] if STATES.key?(params[:state])
    users = users.public_send(STATES.fetch(@state)) if @state
    @pagy, @users = pagy(users)
    @users = @users.load
    @job_posting_counts = JobPosting.where(user: @users).group(:user_id).count
  end
end
