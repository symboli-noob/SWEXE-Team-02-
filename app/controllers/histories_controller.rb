class HistoriesController < ApplicationController
  def index
    @query = params.permit(:q)[:q].to_s.strip
    tasks = Task.search(q: @query, completion: "complete")

    # 完了日時を記録する機能の導入前に作られた履歴も表示する。
    @history_by_date = if Task.column_names.include?("completed_at")
      tasks.reorder(Task.arel_table[:completed_at].desc.nulls_last, id: :desc)
        .group_by { |task| task.completed_at&.in_time_zone&.to_date }
    else
      tasks.reorder(id: :desc).group_by { nil }
    end
  end
end
