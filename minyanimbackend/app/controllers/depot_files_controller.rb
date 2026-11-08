class DepotFilesController < ApplicationController
  skip_before_action :authenticate_request, only: [ :index, :show ]
  before_action :set_depot_file, only: [ :show, :update, :destroy ]

  # Uploaded files live under <app root>/files/<location>/<owner_id>/.
  STORAGE_ROOT = Rails.root.join("files")

  # GET /depot_files[?owner=] — 204 when the owner has no files.
  def index
    if params[:owner].blank?
      render json: DepotFile.all
    else
      files = DepotFile.where(owner_id: params[:owner])
      files.empty? ? head(:no_content) : render(json: files)
    end
  end

  # GET /uniqueFile?owner= — the owner's file, or 204.
  def unique_file
    file = DepotFile.find_by(owner_id: params[:owner])
    file ? render(json: file) : head(:no_content)
  end

  # GET /depot_files/1 — the file contents (PDFs as attachments, everything else inline).
  def show
    return render_not_found("File not found") unless stored_file?(@depot_file.path_file)

    pdf = File.extname(@depot_file.path_file) == ".pdf"
    send_data File.binread(@depot_file.path_file),
              filename: File.basename(@depot_file.path_file),
              type: pdf ? "application/pdf" : "image/*",
              disposition: pdf ? "attachment" : "inline"
  end

  # POST /depot_files (multipart: depot_file[file, file_name, originalName, location, owner_id])
  def create
    @depot_file = DepotFile.new(owner_id: upload_params[:owner_id], file_name: upload_params[:file_name],
                                path_file: store_upload)

    if @depot_file.save
      render json: @depot_file, status: :created
    else
      render json: @depot_file.errors, status: :unprocessable_content
    end
  end

  # PATCH/PUT /depot_files/1
  def update
    if @depot_file.update(depot_file_params)
      render json: @depot_file
    else
      render json: @depot_file.errors, status: :unprocessable_content
    end
  end

  # DELETE /depot_files/1 — removes the record and the owner's upload directory.
  def destroy
    @depot_file.destroy!
    return unless stored_file?(@depot_file.path_file)

    FileUtils.rm_f(@depot_file.path_file)
    FileUtils.rm_rf(File.dirname(@depot_file.path_file))
  end

  private
    def set_depot_file
      @depot_file = DepotFile.find(params.expect(:id))
    end

    def upload_params
      params.expect(depot_file: [ :owner_id, :location, :originalName, :file, :file_name ])
    end

    def depot_file_params
      params.expect(depot_file: [ :owner_id, :path_file, :file_name ])
    end

    # Only files written by store_upload may be served or deleted (path_file is client-editable).
    def stored_file?(path)
      expanded = File.expand_path(path.to_s)
      expanded.start_with?("#{STORAGE_ROOT}/") && File.file?(expanded)
    end

    # Copies the uploaded tempfile into storage and returns its path. Path segments come from
    # the client, so each is reduced to its basename to keep writes inside STORAGE_ROOT.
    def store_upload
      dir = STORAGE_ROOT.join(File.basename(upload_params[:location].to_s), File.basename(upload_params[:owner_id].to_s))
      FileUtils.mkdir_p(dir)

      name = File.basename(upload_params[:file_name].to_s)
      extension = File.extname(upload_params[:originalName].to_s)
      path = dir.join("#{name}#{extension}")
      path = dir.join("#{name}#{rand(1..1000)}#{extension}") if path.exist?

      FileUtils.cp(upload_params[:file].tempfile, path)
      path.to_s
    end
end
