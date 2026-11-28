# Números da home do admin. Cada grupo sai numa consulta só (COUNT ... FILTER),
# em vez de um COUNT por número.
class Admin::Dashboard
  PERIODS = [ 7, 30 ].freeze
  RECENT_LIMIT = 5

  # open, closed (pelo dono ou pela moderação), expired (prazo vencido, sem
  # encerramento) e closed_by_admin, que também conta em closed.
  def job_posting_counts
    @job_posting_counts ||= count_filtered(JobPosting,
      open: "closed_at IS NULL AND deadline_on >= :today",
      closed: "closed_at IS NOT NULL",
      expired: "closed_at IS NULL AND deadline_on < :today",
      closed_by_admin: "closed_by_admin")
  end

  def user_counts
    @user_counts ||= count_filtered(User,
      active: "suspended_at IS NULL",
      suspended: "suspended_at IS NOT NULL",
      unverified: "email_verified_at IS NULL AND suspended_at IS NULL")
  end

  def job_applications_count
    @job_applications_count ||= JobApplication.count
  end

  def categories_count
    @categories_count ||= Category.count
  end

  # { job_postings: { 7 => 2, 30 => 5 }, users: {...}, job_applications: {...} }
  def recent_counts
    @recent_counts ||= { job_postings: JobPosting, users: User, job_applications: JobApplication }
                         .transform_values { |model| count_by_period(model) }
  end

  def pending_reports_count
    @pending_reports_count ||= Report.queued.distinct.count(:job_posting_id)
  end

  def recent_job_postings
    @recent_job_postings ||= JobPosting.recent.includes(:user).limit(RECENT_LIMIT).load
  end

  def recent_users
    @recent_users ||= User.recent.includes(:locality).limit(RECENT_LIMIT).load
  end

  private
    def count_filtered(model, today: Date.current, **conditions)
      columns = conditions.values.map do |condition|
        Arel.sql(model.sanitize_sql_array([ "COUNT(*) FILTER (WHERE #{condition})", { today: } ]))
      end
      conditions.keys.zip(model.unscoped.pick(*columns)).to_h
    end

    def count_by_period(model, now: Time.current)
      columns = PERIODS.map do |days|
        Arel.sql(model.sanitize_sql_array([ "COUNT(*) FILTER (WHERE created_at >= ?)", now - days.days ]))
      end
      PERIODS.zip(model.unscoped.pick(*columns)).to_h
    end
end
