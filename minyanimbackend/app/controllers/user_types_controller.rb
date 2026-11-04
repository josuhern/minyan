class UserTypesController < ApplicationController
    before_action :set_user_type, only: [:show, :update, :destroy]
    before_action :set_default_user_type, only: [:defaultUserType]
    before_action :set_admin_user_type, only: [:adminUserType]
    skip_before_action :authenticate_request, only: [:defaultUserType, :adminUserType]

  # GET /user_types
  def index
    @user_types = UserType.all

    render json: @user_types
  end

  # GET /user_types/1
  def show
    render json: @user_type
  end

  def defaultUserType
    render json: @user_type
  end

  def adminUserType
    render json: @user_type
  end


  # POST /user_types
  def create
    @user_type = UserType.new(user_type_params)

    if @user_type.save
      render json: @user_type, status: :created, location: @user_type
    else
      render json: @user_type.errors, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /user_types/1
  def update
    if @user_type.update(user_type_params)
      render json: @user_type
    else
      render json: @user_type.errors, status: :unprocessable_entity
    end
  end

  # DELETE /user_types/1
  def destroy
    @user_type.destroy
  end

  private
    # Use callbacks to share common setup or constraints between actions.

    def set_default_user_type
      @user_type = UserType.where(name: 'User').first
    end

    def set_admin_user_type
      @user_type = UserType.where(name: 'Admin').first
    end

    def set_user_type
      @user_type = UserType.find(params[:id])
    end

    # Only allow a trusted parameter "white list" through.
    def user_type_params
      params.require(:user_type).permit(:name)
    end
end
