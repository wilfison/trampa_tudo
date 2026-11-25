class MyJobApplicationsController < ApplicationController
  def index
    @pagy, @job_applications = pagy(Current.user.job_applications.includes(job_posting: %i[ user locality ])
                                                .order(created_at: :desc, id: :desc))
  end
end
