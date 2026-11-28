class ApplicationController < ActionController::Base
  # Para a trilha de auditoria (AuditEvent.record).
  before_action { Current.ip_address = request.remote_ip }

  include Authentication
  include RequiresCompleteProfile
  include Pagy::Method

  # Página além da última (link antigo, ou a última página esvaziou depois de
  # remover um item) vai para a última, com os mesmos filtros.
  rescue_from Pagy::RangeError do |error|
    redirect_to error.pagy.page_url(:last)
  end
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern
end
