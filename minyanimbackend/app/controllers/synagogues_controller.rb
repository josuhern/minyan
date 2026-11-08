class SynagoguesController < ApplicationController
  skip_before_action :authenticate_request, only: [ :index, :show, :create ]
  before_action :set_synagogue, only: [ :show, :update, :destroy ]

  # GET /synagogues
  def index
    render json: Synagogue.all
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
      render json: @synagogue.errors, status: :unprocessable_content
    end
  end

  # PATCH/PUT /synagogues/1
  def update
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
