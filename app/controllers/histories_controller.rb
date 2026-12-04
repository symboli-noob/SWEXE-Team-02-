class HistoriesController < ApplicationController
  def index
    @query = params.permit(:q)[:q].to_s.strip
    @history_by_date = Task.history(@query).group_by { |task| task.completed_at&.in_time_zone&.to_date }
  end
end
