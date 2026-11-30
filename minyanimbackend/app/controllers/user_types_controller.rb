class UserTypesController < ApplicationController
  skip_before_action :authenticate_request, only: [ :default_user_type, :admin_user_type ]
  before_action :set_user_type, only: [ :show, :update, :destroy ]
  before_action :require_root, only: [ :create, :update, :destroy ]

  # GET /user_types
  def index
    render json: UserType.all
  end

  # GET /user_types/1
  def show
    render json: @user_type
  end

  # GET /defaultUserType
  def default_user_type
    render json: UserType.find_by(name: UserType::USER)
  end

  # GET /adminUserType
  def admin_user_type
    render json: UserType.find_by(name: UserType::ADMIN)
  end

  # POST /user_types
  def create
    @user_type = UserType.new(user_type_params)

    if @user_type.save
      render json: @user_type, status: :created, location: @user_type
    else
      render json: @user_type.errors, status: :unprocessable_content
    end
  end

  # PATCH/PUT /user_types/1
  def update
    if @user_type.update(user_type_params)
      render json: @user_type
    else
      render json: @user_type.errors, status: :unprocessable_content
    end
  end

  # DELETE /user_types/1
  def destroy
    @user_type.destroy!
  end

  private
    def set_user_type
      @user_type = UserType.find(params.expect(:id))
    end

    def user_type_params
      params.expect(user_type: [ :name ])
    end
end
