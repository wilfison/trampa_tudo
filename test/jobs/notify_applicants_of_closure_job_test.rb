require "test_helper"

class NotifyApplicantsOfClosureJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  test "avisa cada candidato, menos os de conta suspensa" do
    job_posting = job_postings(:pedreiro)
    job_posting.close!
    JobApplication.create!(job_posting: job_postings(:cozinheira), user: users(:ana))
    users(:paulo).update_columns(suspended_at: nil)
    JobApplication.insert!({ job_posting_id: job_posting.id, user_id: users(:paulo).id })
    users(:paulo).update_columns(suspended_at: Time.current)

    ActionMailer::Base.deliveries.clear
    perform_enqueued_jobs { NotifyApplicantsOfClosureJob.perform_now(job_posting) }

    assert_equal %w[ ana.costa@example.com joao@example.com ], ActionMailer::Base.deliveries.flat_map(&:to).sort
  end

  test "vaga apagada antes de o job rodar é descartada" do
    job_posting = job_postings(:encerrada)
    NotifyApplicantsOfClosureJob.perform_later(job_posting)
    job_posting.destroy!

    assert_emails(0) { assert_nothing_raised { perform_enqueued_jobs } }
  end
end
