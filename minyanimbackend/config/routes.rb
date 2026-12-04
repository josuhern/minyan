Rails.application.routes.draw do
  # Paths are part of the public API used by the web and mobile frontends; keep them stable.
  post "/authenticate", to: "authentication#authenticate"
  post "/session/refresh", to: "sessions#refresh"
  delete "/session", to: "sessions#destroy"
  post "/updatePassword", to: "users#update_password"
  post "/forgotPassword", to: "users#forgot_password"
  post "/setPassword", to: "users#set_password"
  post "/users/:id/password_link", to: "users#send_password_link"
  post "/registerSynagogue", to: "synagogues#register"
  get "/defaultUserType", to: "user_types#default_user_type"
  get "/adminUserType", to: "user_types#admin_user_type"
  get "/usersByUser", to: "users#users_by_user"
  get "/activeUsers", to: "users#active_users"
  get "/praysBySynagogue", to: "prays#prays_by_synagogue"
  get "/todayPrays", to: "prays#today_prays"
  get "/getAttendance", to: "minyanims#attendance"

  resources :minyanims
  resources :prays
  resources :users
  resources :user_types
  resources :synagogues

  # Health check for load balancers and container orchestration (200 when the app boots).
  get "up" => "rails/health#show", as: :rails_health_check
end
