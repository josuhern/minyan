Rails.application.routes.draw do
  # Paths are part of the public API used by the web and mobile frontends; keep them stable.
  post "/authenticate", to: "authentication#authenticate"
  post "/updatePassword", to: "users#update_password"
  post "/forgotPassword", to: "users#forgot_password"
  get "/checkEmail", to: "users#check_email"
  get "/defaultUserType", to: "user_types#default_user_type"
  get "/adminUserType", to: "user_types#admin_user_type"
  get "/usersByUser", to: "users#users_by_user"
  get "/activeUsers", to: "users#active_users"
  get "/uniqueFile", to: "depot_files#unique_file"
  get "/praysBySynagogue", to: "prays#prays_by_synagogue"
  get "/todayPrays", to: "prays#today_prays"
  get "/getAttendance", to: "minyanims#attendance"

  resources :minyanims
  resources :prays
  resources :depot_files
  resources :users
  resources :user_types
  resources :synagogues

  # Health check for load balancers and container orchestration (200 when the app boots).
  get "up" => "rails/health#show", as: :rails_health_check
end
