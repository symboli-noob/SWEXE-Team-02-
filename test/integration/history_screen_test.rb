require "test_helper"

class HistoryScreenTest < ActionDispatch::IntegrationTest
  test "Top and the old history URL open the dedicated history page" do
    get root_path
    link = assert_select("a[href=?]", history_path, text: "履歴").first
    get link["href"]
    assert_response :success
    assert_select "h1", text: "履歴"
    assert_select "a[href=?]", root_path, text: /戻る/
    assert_select "form[action=?][method=get] input[name=q]", history_path
    assert_select "summary", text: /設定/

    get root_path(history: 1, q: "掃除")
    assert_redirected_to history_path(q: "掃除")
    follow_redirect!
    assert_select "input[name=q][value=?]", "掃除"
  end

  test "a search for a literal title opens the selected completed task and retains the query on return" do
    query = "100%掃除"
    matches = [ "玄関", "台所" ].map do |place|
      Task.create!(title: query, description: place, status: :completed)
    end
    Task.create!(title: query, status: :in_progress)
    Task.create!(title: "100円掃除", status: :completed)

    matches.each do |task|
      get history_path(q: query)
      assert_select ".history-entry", count: 2
      link = assert_select("a[href=?]", history_detail_path(task, q: query)).first
      assert_match query, link.text
      assert_match "完了", link.text
      get link["href"]
      assert_response :success
      assert_select "h1", text: "履歴詳細"
      assert_select "h2", text: task.title
      assert_select "dd", text: task.description
      back = assert_select("a[href=?]", history_path(q: query), text: /戻る/).first
      get back["href"]
      assert_select "input[name=q][value=?]", query
    end
  end

  test "legacy completions have no invented time, and the two empty states are distinct" do
    get history_path
    assert_select "p", text: "完了したタスクはまだありません。"

    task = Task.create!(title: "花に水をやる", status: :completed, scheduled_at: Time.zone.local(2026, 12, 1, 8))
    # Existing rows may have no completion time even after the new column is introduced.
    task.update_column(:completed_at, nil)
    get history_path
    assert_select "h2", text: "完了日時不明"
    row = assert_select("a[href=?]", history_detail_path(task)).first
    assert_select row, "time", count: 0

    get row["href"]
    assert_response :success
    assert_includes css_select(".task-detail-summary").text, "完了日時不明"
    assert_select ".task-detail-memo", text: "未設定"
    assert_select ".task-detail-summary time, .history-detail-state time", count: 0
    back = assert_select("a[href=?]", history_path, text: /戻る/).first
    get back["href"]
    assert_select "h1", text: "履歴"

    get history_path(q: "該当なし")
    assert_select "p", text: "検索に一致する完了済みタスクはありません。"
    assert_select ".history-entry", count: 0
  end

  test "read-only history details show actual Tokyo completion time separately from scheduled time" do
    task = Task.create!(title: "夜の用事", scheduled_at: Time.zone.local(2026, 12, 3, 8, 45))
    travel_to Time.utc(2026, 12, 3, 15, 1) do
      task.update!(status: :completed)
    end

    get history_detail_path(task)
    assert_response :success
    assert_select ".task-detail-summary time[datetime=?]", "2026-12-04", text: "2026年12月4日（金）"
    assert_select ".task-detail-title time", text: "00:01"
    assert_select ".history-detail-state", text: /完了\s*00:01に完了/
    assert_select "a[href=?]", edit_task_path(task), count: 0
    assert_select "form[action=?]", task_path(task), count: 0
  end

  test "unfinished and missing tasks have no history detail" do
    unfinished = [:not_started, :in_progress].map do |status|
      Task.create!(title: "未完了の用事", status: status)
    end
    (unfinished.map(&:id) + [Task.maximum(:id) + 1]).each do |id|
      get history_detail_path(id)
      assert_response :not_found
    end
  end
end
