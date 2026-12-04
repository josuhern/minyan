class UsersController < ApplicationController
  PROFILE_FIELDS = %i[ name lastname email phone address ].freeze

  skip_before_action :authenticate_request, only: [ :forgot_password, :set_password, :create ]
  before_action :set_user, only: [ :show, :update, :destroy, :send_password_link ]
  limit_attempts :forgot_password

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

  # GET /users/1
  def show
    authorize! @user.nil? || own_account? || current_user.manages_user?(@user)
    render json: @user
  end

  # POST /users — public registration (always a plain User, who chooses a password and is signed in),
  # or a Root/Admin inviting a member, who chooses a password through the invitation.
  # A token that is sent must be valid, so that a manager whose access token expired is told to refresh
  # it instead of being taken for somebody registering.
  def create
    if request.authorization.present?
      @current_session = AuthorizeApiRequest.call(request.headers)
      return render_not_authorized unless @current_session
    end

    current_user&.root? || current_user&.admin? ? invite : register
  end

  # POST /forgotPassword — the same answer whether the email has an account or not.
  def forgot_password
    user = User.find_by_email(params[:email])
    AccountMailer.password_link(user, user.password_link_token).deliver_now if user&.active
    head :no_content
  end

  # POST /setPassword — the member of a valid password link chooses a password; every session ends.
  # The member's row is locked while the link is checked and used, so a link works once even when
  # two requests bring it at the same moment: the second finds the password changed.
  def set_password
    User.transaction do
      user = User.lock.find_by_password_link(params[:token])
      if !user&.active
        render json: { error: "This link is no longer valid" }, status: :unprocessable_content
      elsif user.choose_password(params[:password])
        user.sessions.delete_all
        head :no_content
      else
        render json: user.errors, status: :unprocessable_content
      end
    end
  end

  # POST /updatePassword — always the caller's own password; the other sessions of the member end.
  # The current password is checked with the member's row locked, so of two changes sent at once
  # from two sessions only the first succeeds.
  def update_password
    user = current_user
    user.with_lock do
      if !user.authenticate(params[:current_password].to_s)
        render json: { current_password: [ "is incorrect" ] }, status: :unprocessable_content
      elsif user.choose_password(params[:new_password])
        user.sessions.where.not(id: current_session.id).delete_all
        head :no_content
      else
        render json: user.errors, status: :unprocessable_content
      end
    end
  end

  # POST /users/:id/password_link — an invitation for a member who never chose a password, a reset
  # link otherwise. The member's password and sessions stay as they are until the link is used.
  def send_password_link
    return render_not_found("User not found") unless @user
    authorize! current_user.manages_user?(@user)
    return render json: { error: "User is not active" }, status: :unprocessable_content unless @user.active
    return render json: { error: "User has no valid email" }, status: :unprocessable_content unless @user.mailable?

    token = @user.password_link_token
    (@user.invited? ? AccountMailer.invitation(@user, token) : AccountMailer.password_link(@user, token)).deliver_now
    head :no_content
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
  rescue ActiveRecord::RecordNotFound
    # Deleted while the update waited for the member's row (User#_update_row), or moved out of a
    # synagogue or user type that was deleted meanwhile, with the member (User#lock_synagogue_and_user_type).
    render_not_found("User not found")
  end

  # DELETE /users/1
  def destroy
    return render_not_found("User not found") unless @user
    authorize! !own_account? && current_user.manages_user?(@user)

    @user.destroy!
  end

  private
    def own_account? = @user.id == current_user.id

    def register
      registration = params.expect(user: [ *PROFILE_FIELDS, :synagogue_id, :password ])
      @user = User.new(registration.slice(*PROFILE_FIELDS, :synagogue_id))
      @user.user_type = UserType.find_by(name: UserType::USER)
      @user.active = true

      # The session starts in the transaction of the save: a deletion of the synagogue or the user type
      # that waits for it (User#lock_synagogue_and_user_type) then ends the session with the member.
      session, refresh_token = User.transaction do
        @user.choose_password(registration[:password]) ? Session.start(@user) : raise(ActiveRecord::Rollback)
      end

      if session
        AccountMailer.welcome(@user).deliver_now
        render json: session_tokens(session, refresh_token), status: :created
      else
        render json: @user.errors, status: :unprocessable_content
      end
    end

    # A password sent by the manager is ignored: nobody sets another member's password.
    def invite
      @user = User.new(user_params.slice(*PROFILE_FIELDS, :synagogue_id))
      authorize! @user.synagogue_id.nil? || current_user.manages_synagogue?(@user.synagogue_id)
      authorize! current_user.can_assign_user_type?(user_params[:user_type_id])
      @user.user_type_id = user_params[:user_type_id]
      @user.active = true
      @user.assign_unknown_password

      if @user.save
        AccountMailer.invitation(@user, @user.password_link_token).deliver_now
        head :no_content
      else
        render json: @user.errors, status: :unprocessable_content
      end
    end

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
