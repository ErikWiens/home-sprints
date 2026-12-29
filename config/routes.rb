Rails.application.routes.draw do
  root "sprints#show"

  resource :session, only: %i[new create destroy]
  resource :account, only: %i[show update]
  resource :setting, only: :update
  resource :backlog, only: :show, controller: "backlog"
  resources :sprints, only: %i[index create update destroy] do
    post :start, on: :collection
  end
  resources :stories, only: %i[show create update destroy] do
    patch :move, on: :member
    resources :comments, only: %i[create destroy]
  end
  resources :epics, only: %i[index show create update]

  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "up" => "rails/health#show", as: :rails_health_check
end
