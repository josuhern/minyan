class UsersController < ApplicationController
  PROFILE_FIELDS = %i[ name lastname email phone address ].freeze

  skip_before_action :authenticate_request, only: [ :forgot_password, :check_email, :create ]
  before_action :set_user, only: [ :show, :update, :destroy, :update_password ]

  # GET /users
  def index
    render json: manageable_users
  end

  # GET /usersByUser — everyone for Root, the own synagogue for Admins.
  def users_by_user
    render json: manageable_users
  end

  # GET /activeUsers — active members of the signed-in user's synagogue.
  def active_users
    render json: users_with_type_and_synagogue.where(synagogue_id: current_user.synagogue_id, active: true)
  end

  # GET /checkEmail
  def check_email
    render json: { exist: User.exists?(email: params[:email]) }
  end

  # GET /users/1
  def show
    authorize! @user.nil? || own_account? || current_user.manages_user?(@user)
    render json: @user
  end

  # POST /users — public registration (always a plain User), or a Root/Admin adding a user.
  def create
    manager = AuthorizeApiRequest.call(request.headers)
    manager = nil unless manager&.root? || manager&.admin?

    @user = User.new(user_params.slice(*PROFILE_FIELDS, :synagogue_id))
    if manager
      authorize! @user.synagogue_id.nil? || manager.manages_synagogue?(@user.synagogue_id)
      authorize! manager.can_assign_user_type?(user_params[:user_type_id])
      @user.user_type_id = user_params[:user_type_id]
    else
      @user.user_type = UserType.find_by(name: UserType::USER)
    end
    @user.password = User::DEFAULT_PASSWORD
    @user.active = true

    if @user.save
      ExampleMailer.sample_email(@user).deliver_now
      head :no_content
    else
      render json: @user.errors, status: :unprocessable_content
    end
  end

  # POST /forgotPassword
  def forgot_password
    user = User.find_by(email: params[:email])
    return render_not_found("Email not found") unless user

    new_password = SecureRandom.alphanumeric(10)
    user.password = new_password
    PasswordMailer.password_email(user, new_password).deliver_now if user.save
    head :no_content
  end

  # POST /updatePassword — the own password, or that of a user the caller manages.
  def update_password
    return render_not_found("User not found") unless @user
    authorize! own_account? || current_user.manages_user?(@user)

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
    authorize! own_account? || current_user.manages_user?(@user)

    if @user.update(permitted_changes)
      render json: @user
    else
      render json: @user.errors, status: :unprocessable_content
    end
  end

  # DELETE /users/1
  def destroy
    return render_not_found("User not found") unless @user
    authorize! !own_account? && current_user.manages_user?(@user)

    @user.destroy!
  end

  private
    def own_account? = @user.id == current_user.id

    def manageable_users
      authorize! current_user.root? || current_user.admin?

      users = users_with_type_and_synagogue
      current_user.root? ? users : users.where(synagogue_id: current_user.synagogue_id)
    end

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

    # The forms send the whole user back, so fields the caller may not change are dropped
    # rather than rejected. Nobody changes their own role, synagogue or active flag.
    def permitted_changes
      changes = user_params.slice(*PROFILE_FIELDS)
      return changes if own_account?

      changes.merge!(user_params.slice(:active, :user_type_id))
      changes.merge!(user_params.slice(:synagogue_id)) if current_user.root?
      authorize! current_user.can_assign_user_type?(changes[:user_type_id]) if changes.key?(:user_type_id)
      changes
    end

    def user_params
      params.expect(user: [ *PROFILE_FIELDS, :active, :user_type_id, :synagogue_id ])
    end
end
