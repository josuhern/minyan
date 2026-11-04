class UsersController < ApplicationController
  skip_before_action :authenticate_request, only: [:forgotPassword, :checkEmail, :create]
  before_action :set_user, only: [:show, :update, :destroy, :updatePassword]
  before_action :set_user_by_email, only: [:forgotPassword, :checkEmail]
  before_action :set_users_by_user, only: [:usersByUser]
  before_action :set_active_users, only: [:activeUsers]

  # GET /users
  def index
    #@users = User.all
    columns = <<-SQL
        users.*,
        user_types.name user_type_name,
        synagogues.name synagogue_name
      SQL
    @users = User.select(columns).joins(:user_type, :synagogue)
    render json: @users
  end

  def usersByUser
    render json: @users
  end

  def activeUsers
    render json: @users
  end

  def checkEmail
    if(@user)
      render json: { exist: true}, status: :ok
    else
      render json: { exist: false}, status: :ok
    end
  end

  # GET /users/1
  def show
    render json: @user
  end

  # POST /users
  def create
    @user = User.new(user_params)
    @user.password = "123456"
    @user.active = true
    
    if @user.save
      ExampleMailer.sample_email(@user).deliver
    else
      render json: @user.errors, status: :unprocessable_entity
    end
  end

  def getRepresentantes
    columns = <<-SQL
        users.*,
        user_types.name user_type_name,
        user_types.id user_type_id,
      SQL
    @user = User.joins(:user_type).where(:user_types => { :name => "Representantes" })
    render json: @user
  end

  def forgotPassword
    if @user
      @newpassword = random_password()
      @user.password = @newpassword
      if @user.save
        PasswordMailer.password_email(@user, @newpassword).deliver
      end
    else
      render json: @user.errors, status: :unprocessable_entity
    end
  end

  def updatePassword
    @user.password = params[:newpassword]
    if @user.save
      render json: @user
    else
      render json: @user.errors, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /users/1
  def update
    if @user.update(user_params)
      render json: @user
    else
      render json: @user.errors, status: :unprocessable_entity
    end
  end

  # DELETE /users/1
  def destroy
    @user.destroy
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_user
      #@user = User.find(params[:id])
      columns = <<-SQL
        users.*,
        user_types.name user_type_name,
        synagogues.name synagogue_name,
        synagogues.message synagogue_message
      SQL
      @user = User.select(columns).where(id: params[:id]).joins(:user_type, :synagogue).first
    end

    def set_user_by_email
      @user = User.where(email: params[:email]).first
    end

    def random_password()
      o = []
      o.push ('a'..'z')
      o.push ('A'..'Z')
      o.push (0..9)
      o = o.map { |i| i.to_a }.flatten
      string = (0...10).map { o[rand(o.length)] }.join
      return string
    end

    def set_users_by_user
      columns = <<-SQL
        users.*,
        user_types.name user_type_name,
        synagogues.name synagogue_name
      SQL
      columnsUser = <<-SQL
        users.*,
        user_types.name user_type_name
      SQL
      @user = User.select(columnsUser).where(id: params[:user_id]).joins(:user_type, :synagogue).first
      if(@user.user_type_name == 'Root')
        @users = User.select(columns).joins(:user_type, :synagogue)
      else
        @users = User.select(columns).where(synagogue_id: @user.synagogue_id).joins(:user_type, :synagogue)
      end
    end

    def set_active_users
      columns = <<-SQL
        users.*,
        user_types.name user_type_name,
        synagogues.name synagogue_name
      SQL
      columnsUser = <<-SQL
        users.*,
        user_types.name user_type_name
      SQL
      @user = User.select(columnsUser).where(id: params[:user_id]).joins(:user_type, :synagogue).first
      @users = User.select(columns).where(synagogue_id: @user.synagogue_id, active: true).joins(:user_type, :synagogue)
    end

    # Only allow a trusted parameter "white list" through.
    def user_params
      params.require(:user).permit(:name, :lastname, :email, :phone, :active, :address, :user_type_id, :synagogue_id, :password_digest)
    end
end
