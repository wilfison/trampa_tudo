Rails.application.routes.draw do
  root "home#index"

  resource :session, only: %i[ new create destroy ], path: "sessao", path_names: { new: "entrar" }
  resources :passwords, only: %i[ new create edit update ], param: :token, path: "senhas",
                        path_names: { new: "esqueci", edit: "redefinir" }
  resource :registration, only: %i[ new create ], path: "cadastro", path_names: { new: "" }
  # Com o login com Google ligado, o middleware do OmniAuth atende o POST antes desta rota.
  post "auth/google_oauth2", to: "omniauth_callbacks#passthru", as: :google_login
  get "auth/:provider/callback", to: "omniauth_callbacks#create", constraints: { provider: "google_oauth2" },
                                 as: :google_login_callback
  get "auth/failure", to: "omniauth_callbacks#failure", as: :google_login_failure
  resource :google_registration, only: %i[ new create ], path: "cadastro/google", path_names: { new: "" }
  resource :email_verification, only: %i[ show create ], path: "confirmar-email" do
    post :resend, path: "reenviar"
  end
  resource :profile, only: %i[ edit update destroy ], path: "perfil", path_names: { edit: "" }
  resource :google_identity, only: %i[ new create destroy ], path: "perfil/google", path_names: { new: "vincular" }
  get "termos", to: "legal#terms", as: :terms
  get "privacidade", to: "legal#privacy", as: :privacy
  resources :job_postings, path: "vagas", path_names: { new: "nova", edit: "editar" } do
    resource :job_application, only: %i[ create destroy ], path: "candidatura"
    resource :report, only: %i[ new create ], path: "denuncia", path_names: { new: "" }
    member do
      patch :close, path: "encerrar"
      patch :renew, path: "renovar"
    end
  end
  resources :job_applications, only: [], path: "candidaturas" do
    post :contact, on: :member, path: "contato", to: "job_application_contacts#create"
  end
  resources :categories, only: :show, path: "categorias"
  get "minhas-vagas", to: "my_job_postings#index", as: :my_job_postings
  get "minhas-candidaturas", to: "my_job_applications#index", as: :my_job_applications

  # Protegida pelo Admin::BaseController (config.solid_errors.base_controller_class).
  mount SolidErrors::Engine, at: "/admin/erros"

  namespace :admin do
    root "dashboard#show"
    resources :job_postings, only: %i[ index show destroy ], path: "vagas" do
      resource :closure, only: %i[ create destroy ], path: "encerramento", controller: "job_posting_closures"
      resource :report_review, only: :create, path: "denuncias/revisao"
    end
    resources :reports, only: :index, path: "denuncias"
    resources :categories, except: :show, path: "categorias", path_names: { new: "nova", edit: "editar" }
    resources :audit_events, only: :index, path: "auditoria"
    resources :users, only: :index, path: "usuarios" do
      resource :suspension, only: %i[ create destroy ], path: "suspensao"
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
end
