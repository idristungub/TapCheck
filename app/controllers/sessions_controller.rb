class SessionsController < ApplicationController
  skip_before_action :require_login, only: %i[new create]
  rate_limit to: 10, within: 1.minute, only: :create, with: -> { redirect_to login_path, alert: "Too many tries. Wait a minute." }

  def new
  end

  def create
    if (user = User.authenticate_by(name: params[:name].to_s, password: params[:password].to_s))
      reset_session # A new session stops an old, stolen one from being used.
      session[:user_id] = user.id
      redirect_to root_path
    else
      redirect_to login_path, alert: "The name or password is wrong."
    end
  end

  def destroy
    reset_session
    redirect_to login_path
  end
end
