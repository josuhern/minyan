class MinyanimsController < ApplicationController
  before_action :set_minyanim, only: [ :show, :update, :destroy ]

  # GET /minyanims
  def index
    render json: Minyanim.all
  end

  # GET /getAttendance?pray_id= — every answer for a pray, with the member's name.
  def attendance
    render json: Minyanim.joins(:user)
                         .select("minyanims.*, users.name AS user_name, users.lastname AS user_lastname")
                         .where(pray_id: params[:pray_id])
  end

  # GET /minyanims/1
  def show
    render json: @minyanim
  end

  # POST /minyanims
  # A user has one answer per pray: answering again updates the existing record (200),
  # the first answer creates it (201).
  def create
    existing = Minyanim.find_by(user_id: minyanim_params[:user_id], pray_id: minyanim_params[:pray_id])

    if existing
      if existing.update(minyanim_params)
        render json: existing
      else
        render json: existing.errors, status: :unprocessable_content
      end
    else
      @minyanim = Minyanim.new(minyanim_params)

      if @minyanim.save
        render json: @minyanim, status: :created, location: @minyanim
      else
        render json: @minyanim.errors, status: :unprocessable_content
      end
    end
  end

  # PATCH/PUT /minyanims/1
  def update
    if @minyanim.update(minyanim_params)
      render json: @minyanim
    else
      render json: @minyanim.errors, status: :unprocessable_content
    end
  end

  # DELETE /minyanims/1
  def destroy
    @minyanim.destroy!
  end

  private
    def set_minyanim
      @minyanim = Minyanim.find(params.expect(:id))
    end

    def minyanim_params
      params.expect(minyanim: [ :user_id, :pray_id, :status ])
    end
end
