class MinyanimsController < ApplicationController
  before_action :set_minyanim, only: [:show, :update, :destroy]

  # GET /minyanims
  def index
    @minyanims = Minyanim.all

    render json: @minyanims
  end

  def getAttendance
    columns = <<-SQL
        minyanims.*,
        users.name user_name,
        users.lastname user_lastname
      SQL

    @minyanims = Minyanim.select(columns).where(pray_id: params[:pray_id]).joins(:user)

    render json: @minyanims
  end

  # GET /minyanims/1
  def show
    render json: @minyanim
  end

  # POST /minyanims
  def create
    @status = minyanim_params[:status]
    @update = Minyanim.where(user_id: minyanim_params[:user_id], pray_id: minyanim_params[:pray_id]).first
    if @update
      @update.status = @status
      if @update.update(minyanim_params)
        render json: @update
      else
        render json: @update.errors, status: :unprocessable_entity
      end
    else
      @minyanim = Minyanim.new(minyanim_params)
      if @minyanim.save
        render json: @minyanim, status: :created, location: @minyanim
      else
        render json: @minyanim.errors, status: :unprocessable_entity
      end
    end
  end

  # PATCH/PUT /minyanims/1
  def update
    if @minyanim.update(minyanim_params)
      render json: @minyanim
    else
      render json: @minyanim.errors, status: :unprocessable_entity
    end
  end

  # DELETE /minyanims/1
  def destroy
    @minyanim.destroy
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_minyanim
      @minyanim = Minyanim.find(params[:id])
    end

    # Only allow a trusted parameter "white list" through.
    def minyanim_params
      params.require(:minyanim).permit(:user_id, :pray_id, :status)
    end
end
