class ProblemsController < ApplicationController
  def index
    @repaired, @broken = Problem.unresolved.includes(:reading, :repaired_by, outlet: :site).order(:created_at).partition(&:repaired?)
  end

  def update
    problem = Problem.find(params[:id])
    problem.repair!(note: params[:repair_note].to_s.strip, user: current_user)
    redirect_to problems_path, notice: "Repair saved. #{problem.outlet.name} now needs a new check."
  rescue ActiveRecord::RecordInvalid
    redirect_to problems_path, alert: "Say what you did, in up to 500 characters."
  rescue Problem::AlreadyRepaired
    redirect_to problems_path, alert: "Someone else has already recorded this repair."
  end
end
