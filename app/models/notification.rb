# Um aviso ao usuário, entregue por e-mail e por push. Cada subclasse diz quem
# recebe, quando o aviso ainda vale (due?, conferido de novo na hora do envio,
# porque a vaga pode ter mudado enquanto o job esperava na fila) e o texto do push.
class Notification
  attr_reader :record

  def self.deliver_later(record)
    new(record).deliver_later
  end

  # Em lote: um INSERT na fila para os e-mails e outro para os pushes, só de quem
  # tem algum aparelho assinado.
  def self.deliver_all_later(records)
    notifications = records.map { |record| new(record) }
    ActionMailer.deliver_all_later(*notifications.map(&:mail))
    return unless Vapid.configured?

    subscribed = PushSubscription.where(user_id: notifications.map(&:recipient_id)).distinct.pluck(:user_id).to_set
    ActiveJob.perform_all_later(notifications.select { |notification| notification.recipient_id.in?(subscribed) }.map(&:push_job))
  end

  def initialize(record)
    @record = record
  end

  def deliver_later
    mail.deliver_later
    push_job.enqueue if Vapid.configured? && PushSubscription.exists?(user_id: recipient_id)
  end

  def mail
    raise NotImplementedError
  end

  def push_job
    PushNotificationJob.new(self.class.name, record)
  end

  def deliverable_by_email?
    due? && recipient.notifiable?
  end

  # O e-mail confirmado não importa aqui: a assinatura já está presa a uma sessão da conta.
  def deliverable_by_push?
    due? && !recipient.suspended?
  end

  # { title:, body:, path:, tag: }: o service worker mostra e abre o path no clique.
  def push_message
    raise NotImplementedError
  end

  def recipient
    raise NotImplementedError
  end

  def recipient_id
    recipient.id
  end

  private
    def due?
      raise NotImplementedError
    end

    def routes
      Rails.application.routes.url_helpers
    end

    def deadline
      I18n.l(job_posting.deadline_on, format: :long)
    end
end
