class OutletsController < ApplicationController
  def new
    @outlet = Site.find(params[:site_id]).outlets.new
  end

  def create
    @outlet = Site.find(params[:site_id]).outlets.new(params.expect(outlet: %i[name water sensor_code]))
    if @outlet.save
      redirect_to @outlet.site, notice: "#{@outlet.name} added."
    else
      render :new, status: :unprocessable_entity
    end
  end
end
