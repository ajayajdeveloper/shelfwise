Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Shopify webhooks: one URL per client, so we know whose secret to verify with.
  post "webhooks/:client_code/products_update",
       to: "webhooks/product_updates#create",
       as: :products_update_webhook

  # Defines the root path route ("/")
  # root "posts#index"
end
