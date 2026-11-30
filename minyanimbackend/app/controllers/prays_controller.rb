class PraysController < ApplicationController
  before_action :set_pray, only: [ :show, :update, :destroy ]

  # GET /prays — every pray for Root, the own synagogue's for everyone else.
  def index
    render json: current_user.root? ? Pray.all : Pray.where(synagogue_id: current_user.synagogue_id)
  end

  # GET /praysBySynagogue
  def prays_by_synagogue
    authorize! current_user.member_of?(params[:synagogue_id])
    render json: prays_with_synagogue_name.where(synagogue_id: params[:synagogue_id])
  end

  # GET /todayPrays — "today" in the caller's time zone.
  def today_prays
    authorize! current_user.member_of?(params[:synagogue_id])
    now = Time.now.in_time_zone(params[:timezome])
    render json: prays_with_synagogue_name.where(synagogue_id: params[:synagogue_id], date: now.all_day)
  end

  # GET /prays/1
  def show
    authorize! current_user.member_of?(@pray.synagogue_id)
    render json: @pray
  end

  # POST /prays
  def create
    @pray = Pray.new(pray_params)
    authorize! current_user.root? || current_user.admin?
    authorize! @pray.synagogue_id.nil? || current_user.manages_synagogue?(@pray.synagogue_id)

    if @pray.save
      render json: @pray, status: :created, location: @pray
    else
      render json: @pray.errors, status: :unprocessable_content
    end
  end

  # PATCH/PUT /prays/1
  def update
    authorize! current_user.manages_synagogue?(@pray.synagogue_id)
    @pray.assign_attributes(pray_params)
    authorize! current_user.manages_synagogue?(@pray.synagogue_id)

    if @pray.save
      render json: @pray
    else
      render json: @pray.errors, status: :unprocessable_content
    end
  end

  # DELETE /prays/1
  def destroy
    authorize! current_user.manages_synagogue?(@pray.synagogue_id)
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
