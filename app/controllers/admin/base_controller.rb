# 404 para quem não é admin: o painel não se revela.
class Admin::BaseController < ApplicationController
  layout "admin"

  allow_unauthenticated_access
  before_action :require_admin

  private
    def require_admin
      raise ActionController::RoutingError, "Not Found" unless authenticated? && Current.user.admin?
    end
end
