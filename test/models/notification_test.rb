require "test_helper"

class NotificationTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper
  include ActiveJob::TestHelper

  setup do
    @job_posting = job_postings(:pedreiro)
    @job_application = job_applications(:ana_pedreiro)
  end

  test "deliver_later enfileira o e-mail e o push" do
    create_push_subscription(users(:maria))

    assert_enqueued_email_with JobPostingMailer, :new_application, args: [ @job_application ] do
      assert_enqueued_with(job: PushNotificationJob, args: [ "Notification::NewApplication", @job_application ]) do
        Notification::NewApplication.deliver_later(@job_application)
      end
    end
  end

  test "sem aparelho assinado, só o e-mail entra na fila" do
    assert_enqueued_jobs 1 do
      Notification::NewApplication.deliver_later(@job_application)
    end
    assert_no_enqueued_jobs only: PushNotificationJob
  end

  test "sem as chaves VAPID só o e-mail entra na fila" do
    create_push_subscription(users(:maria))
    private_key = ENV.delete("TT_VAPID_PRIVATE_KEY")

    assert_enqueued_jobs 1 do
      Notification::NewApplication.deliver_later(@job_application)
    end
    assert_no_enqueued_jobs only: PushNotificationJob
  ensure
    ENV["TT_VAPID_PRIVATE_KEY"] = private_key
  end

  test "em lote, um e-mail por registro e o push só de quem tem aparelho assinado" do
    applications = [ job_applications(:joao_pedreiro), @job_application ]
    create_push_subscription(users(:ana))
    @job_posting.close!

    Notification::JobPostingClosed.deliver_all_later(applications)

    assert_enqueued_jobs 2, only: ActionMailer::MailDeliveryJob
    assert_enqueued_with job: PushNotificationJob, args: [ "Notification::JobPostingClosed", @job_application ]
    assert_enqueued_jobs 1, only: PushNotificationJob
  end

  test "o push não exige o e-mail confirmado; o e-mail, sim" do
    users(:maria).update_columns(email_verified_at: nil)
    notification = Notification::NewApplication.new(@job_application.reload)

    assert notification.deliverable_by_push?
    assert_not notification.deliverable_by_email?
  end

  test "conta suspensa não recebe push" do
    users(:maria).update_columns(suspended_at: Time.current)

    assert_not Notification::NewApplication.new(@job_application.reload).deliverable_by_push?
  end

  test "textos do push de cada evento" do
    @job_posting.update!(deadline_on: Date.new(2026, 12, 2))
    travel_to Date.new(2026, 11, 30) do
      assert_equal({ title: "Sua vaga vence em breve",
                     body: "Ajudante de pedreiro fica aberta até 02 de dezembro de 2026. Toque para renovar.",
                     path: "/vagas/#{@job_posting.to_param}", tag: "job-posting-#{@job_posting.id}-deadline" },
                   Notification::DeadlineApproaching.new(@job_posting).push_message)
    end

    @job_posting.close!
    message = Notification::JobPostingClosed.new(@job_application).push_message
    assert_equal "Ajudante de pedreiro foi encerrada pelo dono e não recebe mais candidaturas.", message[:body]
    assert_equal "/minhas-candidaturas", message[:path]

    @job_posting.close_by_admin!(reason: "spam")
    assert_equal "A moderação encerrou Ajudante de pedreiro: Spam ou propaganda.",
                 Notification::ClosedByAdmin.new(@job_posting).push_message[:body]
    assert_not Notification::JobPostingClosed.new(@job_application.reload).deliverable_by_push?
  end

  test "o aviso de vencimento só vale com a vaga ainda vencida" do
    job_posting = job_postings(:vencida)
    assert Notification::Expired.new(job_posting).deliverable_by_push?
    assert_equal "Pescador para a safra saiu da lista. Toque para renovar o prazo.",
                 Notification::Expired.new(job_posting).push_message[:body]

    job_posting.renew!
    assert_not Notification::Expired.new(job_posting).deliverable_by_push?
  end
end
