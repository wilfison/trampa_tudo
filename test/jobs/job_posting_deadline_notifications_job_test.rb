require "test_helper"

class JobPostingDeadlineNotificationsJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  setup do
    @job_posting = job_postings(:pedreiro)
    # Só a pedreiro e a vencida entram na varredura.
    JobPosting.where.not(id: [ @job_posting.id, job_postings(:vencida).id ]).update_all(deadline_on: Date.current + 20)
    job_postings(:vencida).update_columns(deadline_on: Date.current - 30)
  end

  test "lembra o prazo acabando uma vez só por prazo" do
    @job_posting.update_columns(deadline_on: Date.current + JobPosting::DEADLINE_REMINDER_DAYS)

    assert_enqueued_email_with JobPostingMailer, :deadline_approaching, args: [ @job_posting ] do
      JobPostingDeadlineNotificationsJob.perform_now
    end
    assert_equal @job_posting.deadline_on, @job_posting.reload.deadline_reminded_for

    assert_no_enqueued_emails { JobPostingDeadlineNotificationsJob.perform_now }
  end

  test "lembra de novo depois de renovar" do
    @job_posting.update_columns(deadline_on: Date.current + 1, deadline_reminded_for: Date.current + 1)
    @job_posting.renew!

    travel_to Date.current + JobPosting::DEFAULT_DURATION - 2 do
      assert_enqueued_email_with JobPostingMailer, :deadline_approaching, args: [ @job_posting ] do
        JobPostingDeadlineNotificationsJob.perform_now
      end
    end
  end

  test "não lembra antes da hora" do
    @job_posting.update_columns(deadline_on: Date.current + JobPosting::DEADLINE_REMINDER_DAYS + 1)

    assert_no_enqueued_emails { JobPostingDeadlineNotificationsJob.perform_now }
  end

  test "avisa o vencimento ao dono e aos candidatos, uma vez só" do
    @job_posting.update_columns(deadline_on: Date.yesterday, deadline_reminded_for: Date.yesterday)

    assert_enqueued_email_with JobPostingMailer, :expired, args: [ @job_posting ] do
      assert_enqueued_with(job: NotifyApplicantsOfClosureJob, args: [ @job_posting ]) do
        JobPostingDeadlineNotificationsJob.perform_now
      end
    end
    assert_equal Date.yesterday, @job_posting.reload.closure_notified_for
    assert_equal Date.yesterday, @job_posting.expiration_notified_for
    assert_not @job_posting.closure_notice_due?

    assert_no_enqueued_jobs { JobPostingDeadlineNotificationsJob.perform_now }
  end

  test "não avisa vaga encerrada, da moderação, de conta suspensa ou vencida há mais de uma semana" do
    @job_posting.update_columns(deadline_on: Date.current + 1, closed_at: Time.current)
    job_postings(:cozinheira).update_columns(deadline_on: Date.yesterday, closed_at: Time.current, closed_by_admin: true)
    job_postings(:eletricista).update_columns(deadline_on: Date.current + 1)
    job_postings(:vencida).update_columns(deadline_on: Date.current - JobPosting::EXPIRATION_NOTICE_WINDOW - 1)

    assert_no_enqueued_jobs { JobPostingDeadlineNotificationsJob.perform_now }
  end

  test "vaga encerrada e renovada no mesmo dia avisa o dono quando vencer, sem repetir aos candidatos" do
    deadline = Date.current + JobPosting::DEFAULT_DURATION
    @job_posting.update_columns(deadline_on: deadline, closure_notified_for: deadline)

    travel_to deadline + 1 do
      assert_enqueued_email_with JobPostingMailer, :expired, args: [ @job_posting ] do
        JobPostingDeadlineNotificationsJob.perform_now
      end
    end
    assert_no_enqueued_jobs only: NotifyApplicantsOfClosureJob
  end
end
