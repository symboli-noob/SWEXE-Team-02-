require "test_helper"

class CompletionHistoryTest < ActionDispatch::IntegrationTest
  test "status updates record completion and keep it when editing task details" do
    task = Task.create!(title: "履歴用の予定")
    travel_to Time.zone.local(2026, 12, 4, 9) do
      patch task_path(task), params: { task: { status: "completed" } }
      assert_redirected_to root_path
      assert_equal Time.current, task.reload.completed_at
    end
    completed_at = task.completed_at
    patch task_path(task), params: { task: { title: "変更した予定" } }
    assert_redirected_to task_path(task)
    assert_equal completed_at, task.reload.completed_at

    patch task_path(task), params: { task: { status: "not_started" } }
    assert_redirected_to root_path
    assert_nil task.reload.completed_at
  end

  test "legacy history entry uses completed title search and completion order" do
    Task.delete_all
    older = newer = nil
    travel_to Time.zone.local(2026, 12, 3, 9) do
      older = Task.create!(title: "買い物 昨日", status: :completed)
    end
    travel_to Time.zone.local(2026, 12, 4, 9) do
      newer = Task.create!(title: "買い物 今日", status: :completed)
    end
    unknown = Task.create!(title: "買い物 日時不明")
    unknown.update_columns(status: Task.statuses[:completed])
    Task.create!(title: "掃除", status: :completed)
    Task.create!(title: "買い物 未完了")

    get root_path, params: { history: "1", q: "買い物" }
    assert_response :success
    assert_equal [newer, older, unknown].map { |task| "task_#{task.id}" },
      css_select(".task-card").map { |card| card["id"] }
  end
end
