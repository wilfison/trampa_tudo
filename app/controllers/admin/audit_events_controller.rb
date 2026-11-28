# Trilha de auditoria, só leitura. user_id pega a conta como autora ou como alvo.
class Admin::AuditEventsController < Admin::BaseController
  def index
    events = AuditEvent.recent.includes(:actor, :subject)
    @event = params[:event] if AuditEvent::ACTIONS.key?(params[:event])
    events = events.where(action: @event) if @event
    @user_id = params[:user_id].to_i if params[:user_id].to_i.positive?
    events = events.involving(@user_id) if @user_id
    @from, @to = parse_date(params[:from]), parse_date(params[:to])
    events = events.between(@from, @to) if @from || @to
    @pagy, @audit_events = pagy(events)
    @filtered_user = User.find_by(id: @user_id) if @user_id
  end

  private
    # Fora da faixa o Postgres recusa o timestamp; texto longo demais levanta ArgumentError.
    def parse_date(value)
      date = Date.iso8601(value.to_s)
      date if date.between?(Date.new(2000), Date.current + 1.day)
    rescue ArgumentError
      nil
    end
end
