class MinyanimsController < ApplicationController
  before_action :require_root, only: :index
  before_action :set_minyanim, only: [ :show, :update, :destroy ]

  # GET /minyanims
  def index
    render json: Minyanim.all
  end

  # GET /getAttendance — answers for a pray of the caller's synagogue, with each member's name.
  def attendance
    pray = Pray.find(params[:pray_id])
    authorize! current_user.member_of?(pray.synagogue_id)

    render json: Minyanim.joins(:user)
                         .select("minyanims.*, users.name AS user_name, users.lastname AS user_lastname")
                         .where(pray_id: pray.id)
  end

  # GET /minyanims/1
  def show
    render json: @minyanim
  end

  # POST /minyanims — records the caller's own answer; a second answer for the same pray updates the first.
  def create
    authorize! minyanim_params[:user_id] == current_user.id
    pray = Pray.find_by(id: minyanim_params[:pray_id])
    authorize! pray.nil? || current_user.member_of?(pray.synagogue_id)

    # One answer per member and pray, also when two answers arrive at once (Minyanim.lock_answer). A pray
    # that does not exist takes no lock: a new answer to it is refused. The first answer is locked while
    # it is found: one that a deletion of its member or its pray is destroying is waited for, and then
    # not found, and the answer is written as a new one, which the deletion refuses ("must exist").
    Minyanim.transaction do
      Minyanim.lock_answer(current_user.id, pray.id) if pray
      existing = Minyanim.lock.find_by(user_id: current_user.id, pray_id: minyanim_params[:pray_id])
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
  end

  # PATCH/PUT /minyanims/1 — only the answer itself can change.
  def update
    if @minyanim.update(minyanim_params.slice(:status))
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
    # Answers belong to the user who gave them.
    def set_minyanim
      @minyanim = Minyanim.find(params.expect(:id))
      authorize! current_user.root? || @minyanim.user_id == current_user.id
    end

    def minyanim_params
      params.expect(minyanim: [ :user_id, :pray_id, :status ])
    end
end
