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
      assert_select "a[href*='from=history']", count: 2
      link = assert_select("a[href=?]", task_path(task, from: "history", q: query)).first
      assert_match query, link.text
      assert_match "完了", link.text
      get link["href"]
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
    task.update_column(:completed_at, nil) if task.has_attribute?(:completed_at)
    get history_path
    assert_select "h2", text: "完了日時不明"
    row = assert_select("a[href=?]", task_path(task, from: "history")).first
    assert_select row, "time", count: 0

    get history_path(q: "該当なし")
    assert_select "p", text: "検索に一致する完了済みタスクはありません。"
    assert_select "a[href*='from=history']", count: 0
  end
end
