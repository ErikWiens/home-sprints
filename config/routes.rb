Rails.application.routes.draw do
  root "sprints#show"

  resource :session, only: %i[new create destroy]
  resource :account, only: %i[show update]

  resources :boards, only: %i[index show create update] do
    get :sprint, to: "sprints#show"
    resource :backlog, only: :show, controller: "backlog"
    resources :sprints, only: %i[index create] do
      post :start, on: :collection
    end
    resources :epics, only: %i[index create]
    resources :stories, only: :create
    resources :memberships, only: %i[create destroy]
  end

  resources :sprints, only: %i[update destroy]
  resources :epics, only: %i[show update]
  resources :stories, only: %i[show update destroy] do
    patch :move, on: :member
    patch :transfer, on: :member
    resources :comments, only: %i[create destroy]
    resources :files, only: :create
  end
  resources :files, only: %i[show destroy] do
    patch :restore, on: :member
  end

  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "up" => "rails/health#show", as: :rails_health_check
end
