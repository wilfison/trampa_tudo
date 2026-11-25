class MyJobApplicationsController < ApplicationController
  def index
    @job_applications = Current.user.job_applications.includes(job_posting: %i[ user locality ])
                               .order(created_at: :desc).limit(HomeController::JOB_POSTINGS_LIMIT)
  end
end
