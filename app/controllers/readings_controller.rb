class ReadingsController < ApplicationController
  before_action { @outlet = Outlet.find(params[:outlet_id]) }

  # The history that opens inside a row.
  def index
    @readings = @outlet.readings.includes(:user).newest_first.limit(12)
  end

  # Replaces only the row and the totals, so the page doesn't jump while someone works down the list.
  def create
    begin
      @outlet.record!(celsius: params[:celsius], user: current_user)
    rescue ActiveRecord::RecordInvalid
      error = "Enter a temperature from 0 to 100."
    end

    @outlet.reload
    render status: error ? :unprocessable_entity : :ok, turbo_stream: [
      turbo_stream.replace(@outlet, partial: "outlets/outlet", locals: { outlet: @outlet, error: }),
      turbo_stream.replace("totals", partial: "sites/totals", locals: { outlets: @outlet.site.outlets.includes(:open_problem) })
    ]
  end
end
