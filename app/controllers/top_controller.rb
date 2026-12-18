class TopController < ApplicationController
  def show
    filters = params.permit(:q, :priority, :completion, :sort)
    return redirect_to history_path(filters.slice(:q).compact_blank) if params[:history] == "1"

    @now = Time.current

    if params[:search] == "1" || filters.values.any?(&:present?)
      @mode = :search
      @sections = [["検索結果", Task.search(filters)]]
    else
      @mode = :today
      today = Task.where(scheduled_at: @now.all_day).order(:scheduled_at, :id)
      finished, pending = today.partition(&:completed?)
      @sections = [["いま やること", pending], ["終わったこと", finished]]
    end
  end
end
