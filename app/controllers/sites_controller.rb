class SitesController < ApplicationController
  def index
    @sites = Site.order(:name)
    @problems = Problem.unresolved.joins(:outlet).group("outlets.site_id").count
    @due = Outlet.due.group(:site_id).count
  end

  def show
    @site = Site.find(params[:id])
    @outlets = @site.outlets.includes(:open_problem).order(:name)
  end

  def new
    @site = Site.new
  end

  def create
    @site = Site.new(params.expect(site: %i[name postcode]))
    @site.area = PostcodeLookup.area(@site.postcode) if @site.valid?
    if @site.save
      redirect_to @site, notice: "Building added. Now add its taps and showers."
    else
      render :new, status: :unprocessable_entity
    end
  rescue PostcodeLookup::NotFound
    @site.errors.add(:postcode, "wasn't found")
    render :new, status: :unprocessable_entity
  end
end
