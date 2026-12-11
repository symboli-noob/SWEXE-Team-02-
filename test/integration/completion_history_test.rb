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
    get history_path
    assert_select "a[href=?] .history-title", history_detail_path(task), text: "変更した予定"
    assert_select "a[href=?] time", history_detail_path(task), text: "09:00"

    patch task_path(task), params: { task: { status: "not_started" } }
    assert_redirected_to root_path
    assert_nil task.reload.completed_at
    get history_path
    assert_select "a[href=?]", history_detail_path(task), count: 0
    get history_detail_path(task)
    assert_response :not_found
  end

  test "legacy history redirects to matching completions grouped at Tokyo midnight" do
    Task.delete_all
    before_midnight = at_midnight = after_midnight = nil
    travel_to Time.utc(2026, 12, 3, 14, 59) do
      before_midnight = Task.create!(title: "買い物 昨日", status: :completed)
    end
    travel_to Time.utc(2026, 12, 3, 15, 0) do
      at_midnight = Task.create!(title: "買い物 日付変更時", status: :completed)
    end
    travel_to Time.utc(2026, 12, 3, 15, 1) do
      after_midnight = Task.create!(title: "買い物 今日", status: :completed)
    end
    unknown = Task.create!(title: "買い物 日時不明")
    unknown.update_columns(status: Task.statuses[:completed])
    Task.create!(title: "掃除", status: :completed)
    Task.create!(title: "買い物 未完了")

    get root_path, params: { history: "1", q: "買い物" }
    assert_redirected_to history_path(q: "買い物")
    follow_redirect!
    assert_response :success
    expected_links = [after_midnight, at_midnight, before_midnight, unknown].map do |task|
      history_detail_path(task, q: "買い物")
    end
    assert_equal expected_links, css_select(".history-entry").map { |row| row["href"] }

    groups = css_select(".history-day").map do |day|
      [day.at_css("h2").text.strip, day.css(".history-time").map(&:text)]
    end
    assert_equal [["2026年12月4日（金）", ["00:01", "00:00"]],
                  ["2026年12月3日（木）", ["23:59"]],
                  ["完了日時不明", ["―"]]], groups
  end
end
