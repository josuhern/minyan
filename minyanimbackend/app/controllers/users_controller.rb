class UsersController < ApplicationController
  skip_before_action :authenticate_request, only: [ :forgot_password, :check_email, :create ]
  before_action :set_user, only: [ :show, :update, :destroy, :update_password ]
  before_action :set_requesting_user, only: [ :users_by_user, :active_users ]

  # GET /users
  def index
    render json: users_with_type_and_synagogue
  end

  # GET /usersByUser?user_id= — Root users see everyone; others see their synagogue.
  def users_by_user
    users = users_with_type_and_synagogue
    users = users.where(synagogue_id: @requesting_user.synagogue_id) unless @requesting_user.user_type_name == "Root"
    render json: users
  end

  # GET /activeUsers?user_id= — active members of the requesting user's synagogue.
  def active_users
    render json: users_with_type_and_synagogue.where(synagogue_id: @requesting_user.synagogue_id, active: true)
  end

  # GET /checkEmail?email=
  def check_email
    render json: { exist: User.exists?(email: params[:email]) }
  end

  # GET /users/1 — responds with JSON null when the user does not exist.
  def show
    render json: @user
  end

  # POST /users — registration (public) and admin-created accounts.
  # New accounts start active with the default password, which is emailed to the user.
  def create
    @user = User.new(user_params)
    @user.password = User::DEFAULT_PASSWORD
    @user.active = true

    if @user.save
      ExampleMailer.sample_email(@user).deliver_now
      head :no_content
    else
      render json: @user.errors, status: :unprocessable_content
    end
  end

  # POST /forgotPassword — replaces the password with a random one and emails it.
  def forgot_password
    user = User.find_by(email: params[:email])
    return render_not_found("Email not found") unless user

    new_password = SecureRandom.alphanumeric(10)
    user.password = new_password
    PasswordMailer.password_email(user, new_password).deliver_now if user.save
    head :no_content
  end

  # POST /updatePassword (id, newpassword)
  def update_password
    return render_not_found("User not found") unless @user

    @user.password = params[:newpassword]
    if @user.save
      render json: @user
    else
      render json: @user.errors, status: :unprocessable_content
    end
  end

  # PATCH/PUT /users/1
  def update
    return render_not_found("User not found") unless @user

    if @user.update(user_params)
      render json: @user
    else
      render json: @user.errors, status: :unprocessable_content
    end
  end

  # DELETE /users/1
  def destroy
    return render_not_found("User not found") unless @user

    @user.destroy!
  end

  private
    def users_with_type_and_synagogue
      User.joins(:user_type, :synagogue)
          .select("users.*, user_types.name AS user_type_name, synagogues.name AS synagogue_name")
    end

    def set_user
      @user = User.joins(:user_type, :synagogue)
                  .select("users.*, user_types.name AS user_type_name, synagogues.name AS synagogue_name, " \
                          "synagogues.message AS synagogue_message")
                  .find_by(id: params[:id])
    end

    def set_requesting_user
      @requesting_user = User.joins(:user_type, :synagogue)
                             .select("users.*, user_types.name AS user_type_name")
                             .find_by(id: params[:user_id])
      render_not_found("User not found") unless @requesting_user
    end

    def user_params
      params.expect(user: [ :name, :lastname, :email, :phone, :active, :address, :user_type_id, :synagogue_id, :password_digest ])
    end
end
