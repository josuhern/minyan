# Be sure to restart your server when you modify this file.

# The web frontend and the mobile (Cordova) builds call this API from other origins,
# so any origin may call any resource with the methods the frontend uses.
# Read more: https://github.com/cyu/rack-cors

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins "*"

    resource "*",
      headers: :any,
      methods: [ :get, :post, :put, :patch, :delete, :options, :head ]
  end
end
