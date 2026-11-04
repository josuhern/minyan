class SynagoguesController < ApplicationController
  before_action :set_synagogue, only: [:show, :update, :destroy]
  skip_before_action :authenticate_request, only: [:index, :show, :create]

  # GET /synagogues
  def index
    @synagogues = Synagogue.all

    render json: @synagogues
  end

  # GET /synagogues/1
  def show
    render json: @synagogue
  end

  # POST /synagogues
  def create
    @synagogue = Synagogue.new(synagogue_params)

    if @synagogue.save
      render json: @synagogue, status: :created, location: @synagogue
    else
      render json: @synagogue.errors, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /synagogues/1
  def update
    if @synagogue.update(synagogue_params)
      render json: @synagogue
    else
      render json: @synagogue.errors, status: :unprocessable_entity
    end
  end

  # DELETE /synagogues/1
  def destroy
    @synagogue.destroy
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_synagogue
      @synagogue = Synagogue.find(params[:id])
    end

    # Only allow a trusted parameter "white list" through.
    def synagogue_params
      params.require(:synagogue).permit(:name, :address, :phone, :message)
    end
end
