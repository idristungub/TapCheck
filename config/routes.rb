Rails.application.routes.draw do
  root "sites#index"

  resources :sites, only: %i[show new create] do
    resources :outlets, only: %i[new create]
  end
  resources :outlets, only: [] do
    resources :readings, only: %i[index create]
  end
  resources :problems, only: %i[index update]

  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  namespace(:api) { resources :readings, only: :create }

  # For a load balancer or Docker to check that the app is running.
  get "up", to: "rails/health#show", as: :rails_health_check
end
