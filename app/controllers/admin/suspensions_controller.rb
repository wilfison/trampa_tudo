class Admin::SuspensionsController < Admin::BaseController
  before_action :set_user

  def create
    if @user.admin?
      redirect_back_to_users alert: "Não é possível suspender um admin."
    else
      # Suspender de novo trocaria a data da suspensão e duplicaria o evento.
      AuditEvent.record("user.suspend", subject: @user) { @user.suspend! } unless @user.suspended?
      redirect_back_to_users notice: "Conta de #{@user.name} suspensa."
    end
  end

  def destroy
    AuditEvent.record("user.reactivate", subject: @user) { @user.reactivate! } if @user.suspended?
    redirect_back_to_users notice: "Conta de #{@user.name} reativada."
  end

  private
    def set_user
      @user = User.find(params[:user_id])
    end

    # Mantém a busca de onde o admin veio.
    def redirect_back_to_users(**flash)
      redirect_back_or_to admin_users_path, status: :see_other, **flash
    end
end
