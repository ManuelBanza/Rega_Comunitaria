Rails.application.routes.draw do
  mount_avo
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", :as => :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Authentication routes (handled by Devise)
  devise_for :users, controllers: {
    invitations: "custom_invitations"
  }

  # Dashboard for authenticated users
  get "dashboard", to: "dashboard#index"

  namespace :dashboard do
    resources :points do
      collection do
        get :download
      end
    end
  end

  # API routes
  resources :points, only: [:index], defaults: {format: :json}

  # HTML routes for Turbo
  resources :points, only: [] do
    member do
      get :overview
    end
  end

  # Home page
  get "home/index"

  # Defines the root path route ("/")
  root "home#index"
end
