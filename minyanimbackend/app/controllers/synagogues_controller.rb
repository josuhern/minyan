class SynagoguesController < ApplicationController
  skip_before_action :authenticate_request, only: [ :index, :show, :register ]
  before_action :set_synagogue, only: [ :show, :update, :destroy ]
  before_action :require_root, only: [ :create, :destroy ]

  # GET /synagogues
  def index
    render json: Synagogue.all
  end

  # GET /synagogues/1
  def show
    render json: @synagogue
  end

  # POST /registerSynagogue — public: creates a synagogue together with its Admin account, who chooses
  # a password and is signed in.
  def register
    synagogue = Synagogue.new(synagogue_params)
    registration = params.expect(user: [ *UsersController::PROFILE_FIELDS, :password ])
    admin = User.new(registration.slice(*UsersController::PROFILE_FIELDS))
    admin.assign_attributes(synagogue: synagogue, user_type: UserType.find_by(name: UserType::ADMIN), active: true)

    # The session starts in the transaction of the save, as in UsersController#register.
    session, refresh_token = Synagogue.transaction do
      synagogue.save!
      admin.choose_password(registration[:password]) || raise(ActiveRecord::RecordInvalid, admin)
      Session.start(admin)
    end
    AccountMailer.welcome(admin).deliver_now
    render json: { synagogue: synagogue, **session_tokens(session, refresh_token) }, status: :created, location: synagogue
  rescue ActiveRecord::RecordInvalid => e
    render json: e.record.errors, status: :unprocessable_content
  end

  # POST /synagogues
  def create
    @synagogue = Synagogue.new(synagogue_params)

    if @synagogue.save
      render json: @synagogue, status: :created, location: @synagogue
    else
      render json: @synagogue.errors, status: :unprocessable_content
    end
  end

  # PATCH/PUT /synagogues/1
  def update
    authorize! current_user.manages_synagogue?(@synagogue.id)

    if @synagogue.update(synagogue_params)
      render json: @synagogue
    else
      render json: @synagogue.errors, status: :unprocessable_content
    end
  end

  # DELETE /synagogues/1
  def destroy
    @synagogue.destroy!
  end

  private
    def set_synagogue
      @synagogue = Synagogue.find(params.expect(:id))
    end

    def synagogue_params
      params.expect(synagogue: [ :name, :address, :phone, :message ])
    end
end
