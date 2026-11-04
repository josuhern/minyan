Rails.application.routes.draw do
  post '/authenticate', to: 'authentication#authenticate'
  post '/updatePassword', to: 'users#updatePassword'
  post '/forgotPassword', to: 'users#forgotPassword'
  get '/checkEmail', to: 'users#checkEmail'
  get '/defaultUserType', to: 'user_types#defaultUserType'
  get '/adminUserType', to: 'user_types#adminUserType'
  get '/usersByUser', to: 'users#usersByUser'
  get '/activeUsers', to: 'users#activeUsers'
  get '/uniqueFile', to: 'depot_files#uniqueFile'
  get '/praysBySynagogue', to: 'prays#praysBySynagogue'
  get '/todayPrays', to: 'prays#todayPrays'
  get '/getAttendance', to: 'minyanims#getAttendance'
  resources :minyanims
  resources :prays
  resources :depot_files
  resources :users
  resources :user_types
  resources :synagogues
  # For details on the DSL available within this file, see http://guides.rubyonrails.org/routing.html
end
