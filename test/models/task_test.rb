require "test_helper"

class TaskTest < ActiveSupport::TestCase
  test "completion time follows status transitions and survives ordinary edits" do
    task = Task.create!(title: "買い物")
    assert_nil task.completed_at

    travel_to Time.zone.local(2026, 12, 4, 9) do
      task.update!(status: :completed)
      assert_equal Time.current, task.reload.completed_at
    end
    original_time = task.completed_at

    travel_to Time.zone.local(2026, 12, 4, 10) do
      task.update!(title: "買い物を済ませた", description: "牛乳", status: :completed)
      assert_equal original_time, task.reload.completed_at
      task.update!(status: :in_progress)
      assert_nil task.reload.completed_at
      task.update!(status: :completed)
      assert_equal Time.current, task.reload.completed_at
    end
  end

  test "creating a completed task records its completion time" do
    travel_to Time.zone.local(2026, 12, 4, 11) do
      task = Task.create!(title: "掃除", status: :completed)
      assert_equal Time.current, task.reload.completed_at
    end
  end

  test "failed validation does not record a completion time" do
    task = Task.create!(title: "洗濯")
    refute task.update(title: "", status: :completed)
    assert_predicate task.reload, :not_started?
    assert_nil task.completed_at
  end

  test "legacy completed tasks remain undated after editing" do
    task = Task.create!(title: "昔の用事", scheduled_at: 1.day.ago)
    task.update_columns(status: Task.statuses[:completed], completed_at: nil)
    task.reload.update!(description: "内容だけ変更", status: :completed)

    assert_nil task.reload.completed_at
    assert_includes Task.history, task
    assert_includes Task.history("昔の"), task
  end

  test "history orders completion times newest first and unknown times last" do
    Task.delete_all
    older = newer = same_time = nil
    travel_to Time.zone.local(2026, 12, 3, 23, 59) do
      older = Task.create!(title: "昨日", status: :completed)
    end
    travel_to Time.zone.local(2026, 12, 4, 9) do
      newer = Task.create!(title: "今日", status: :completed)
      same_time = Task.create!(title: "同時刻", status: :completed)
    end
    unknown = Task.create!(title: "日時不明", scheduled_at: 1.year.from_now)
    unknown.update_columns(status: Task.statuses[:completed])
    Task.create!(title: "未完了")

    assert_equal [same_time, newer, older, unknown].map(&:id), Task.history.pluck(:id)
  end

  test "history searches completed titles with literal wildcard characters" do
    Task.delete_all
    matching = Task.create!(title: "買い物100%_!", status: :completed)
    Task.create!(title: "買い物100円", status: :completed)
    Task.create!(title: "買い物100%_! 未完了")

    assert_equal [matching.id], Task.history(" 100%_! ").pluck(:id)
    assert_equal 2, Task.history(" ").count
    assert_equal 2, Task.history.count
    assert_empty Task.history("存在しない名前")
  end
end
