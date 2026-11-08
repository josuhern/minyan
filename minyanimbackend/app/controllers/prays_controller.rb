class PraysController < ApplicationController
  before_action :set_pray, only: [ :show, :update, :destroy ]

  # GET /prays
  def index
    render json: Pray.all
  end

  # GET /praysBySynagogue?synagogue_id=
  def prays_by_synagogue
    render json: prays_with_synagogue_name.where(synagogue_id: params[:synagogue_id])
  end

  # GET /todayPrays?synagogue_id=&timezome=<IANA zone>
  # "Today" is the current day in the caller's time zone (the param name is part of the API).
  def today_prays
    now = Time.now.in_time_zone(params[:timezome])
    render json: prays_with_synagogue_name.where(synagogue_id: params[:synagogue_id], date: now.all_day)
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
      render json: @pray.errors, status: :unprocessable_content
    end
  end

  # PATCH/PUT /prays/1
  def update
    if @pray.update(pray_params)
      render json: @pray
    else
      render json: @pray.errors, status: :unprocessable_content
    end
  end

  # DELETE /prays/1
  def destroy
    @pray.destroy!
  end

  private
    def set_pray
      @pray = Pray.find(params.expect(:id))
    end

    def pray_params
      params.expect(pray: [ :synagogue_id, :name, :description, :special, :date ])
    end

    def prays_with_synagogue_name
      Pray.joins(:synagogue).select("prays.*, synagogues.name AS synagogue_name")
    end
end
