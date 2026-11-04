class PraysController < ApplicationController
  before_action :set_pray, only: [:show, :update, :destroy]
  before_action :set_parys_by_synagogue, only: [:praysBySynagogue]
  before_action :set_today_prays, only: [:todayPrays]

  # GET /prays
  def index
    @prays = Pray.all

    render json: @prays
  end

  def todayPrays
    render json: @prays
  end

  def praysBySynagogue
    render json: @prays
  end

  # GET /prays/1
  def show
    render json: @pray
  end

  # POST /prays
  def create
    @pray = Pray.new(pray_params)

    if @pray.save
      render json: @pray, status: :created, location: @pray
    else
      render json: @pray.errors, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /prays/1
  def update
    if @pray.update(pray_params)
      render json: @pray
    else
      render json: @pray.errors, status: :unprocessable_entity
    end
  end

  # DELETE /prays/1
  def destroy
    @pray.destroy
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_pray
      @pray = Pray.find(params[:id])
    end

    # Only allow a trusted parameter "white list" through.
    def pray_params
      params.require(:pray).permit(:synagogue_id, :name, :description, :special, :date)
    end

    def set_parys_by_synagogue
      columns = <<-SQL
        prays.*,
        synagogues.name synagogue_name
      SQL

      @prays = Pray.select(columns).where(synagogue_id: params[:synagogue_id]).joins(:synagogue)
    end

    def set_today_prays
      tzone = params[:timezome]
      columns = <<-SQL
        prays.*,
        synagogues.name synagogue_name
      SQL

      @prays = Pray.select(columns).where(synagogue_id: params[:synagogue_id], date: (Time.now.in_time_zone(tzone).beginning_of_day..Time.now.in_time_zone(tzone).end_of_day)).joins(:synagogue)
    end
end
