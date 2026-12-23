Rails.application.routes.draw do
  root "welcome#index"
  get "up" => "rails/health#show", as: :rails_health_check

  devise_for :users, controllers: {
    omniauth_callbacks: "users/omniauth_callbacks", registrations: "users/registrations",
    sessions: "users/sessions", passwords: "users/passwords"
  }
  devise_scope(:user) { delete "users/google", to: "users/registrations#scollega_google", as: :user_google }

  resource :enter, only: :create, controller: "enter"
  get "enter", to: "enter#index"
  resources(:requests, only: %i[index create destroy]) { patch :accetta, on: :member }

  resources :condominios do
    member do
      patch :codice
      post :cartella
    end
    resources :condominos, only: %i[index destroy] do
      patch :eleva, on: :member
      patch :cedi, on: :member
    end
    resource :invito, only: %i[new create], controller: "inviti"
    resource :comunicazione, only: %i[new create], controller: "comunicazioni"
    resources :posts, only: :create
    resources :events
  end
  resources(:posts, only: %i[show destroy]) { resources :comments, only: %i[create destroy] }

  get "admin", to: "admin#index"
  namespace :admin do
    resources(:utenti, only: :destroy) { patch :eleva, on: :member }
    resource :comunicazione, only: %i[new create], controller: "comunicazioni"
  end

  resources :contacts, only: %i[new create]
  resource :stato, only: %i[show create], controller: "stato"

  # Qui i file passano solo dai moduli: il caricamento diretto di Rails, aperto a chiunque, resta chiuso.
  post "rails/active_storage/direct_uploads", to: ->(_env) { [ 404, {}, [] ] }
end
