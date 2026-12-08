Rails.application.routes.draw do
  resources :recipes do
    resource :weekly_plan, only: %i[ create destroy ], module: :recipes
    resource :duplicate, only: :create, module: :recipes
  end
  resource :weekly_plan, only: :destroy do
    resource :wizard, only: %i[ show create ], module: :weekly_plans
  end
  resource :shopping_list, only: :show
  resources :stocked_items, only: %i[ create destroy ]
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "recipes#index"
end
