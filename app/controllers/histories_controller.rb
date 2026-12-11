class HistoriesController < ApplicationController
  before_action :set_query

  def index
    @history_by_date = Task.history(@query).group_by { |task| task.completed_at&.in_time_zone&.to_date }
  end

  def show
    @task = Task.completed.find(params[:id])
  end

  private

  def set_query
    @query = params.permit(:q)[:q].to_s.strip
  end
end
