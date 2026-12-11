require "test_helper"
require "uri"

class TaskPhotoLocationTest < ActionDispatch::IntegrationTest
  test "new and edit forms accept an optional photo and location" do
    task = Task.create!(title: "買い物", location: "駅前のスーパー")
    [ new_task_path, edit_task_path(task) ].each do |path|
      get path
      assert_response :success
      assert_select "form[enctype='multipart/form-data']"
      assert_select "input[type=file][name='task[photo]']"
      assert_select "input[name='task[location]']"
      assert_select "input[name='task[photo]'][required]", count: 0
    end
    assert_select "input[name='task[location]'][value='駅前のスーパー']"
  end

  test "create saves an uploaded photo and location for the selected record" do
    assert_difference "Task.count", 1 do
      post tasks_path, params: { task: {
        title: "買い物", location: "駅前のスーパー", photo: photo_upload
      } }
    end
    assert_redirected_to tasks_path
    task = Task.order(:id).last.reload
    assert_equal "駅前のスーパー", task.location
    assert_predicate task.photo, :attached?
    assert_equal File.binread(file_fixture("photo.png")), task.photo.download
    get task_path(task)
    assert_selected_photo task
    assert_location "駅前のスーパー"
  end

  test "omitting both fields keeps them optional and shows fallback values" do
    post tasks_path, params: { task: { title: "散歩" } }
    assert_redirected_to tasks_path
    task = Task.order(:id).last
    assert_not task.photo.attached?
    get task_path(task)
    assert_select "dt", text: "写真"
    assert_select "dd", text: "写真なし"
    assert_location "未設定"
  end

  test "editing location preserves the saved photo and completion time" do
    task = Task.create!(title: "買い物", status: :completed, location: "駅前", photo: photo_upload)
    blob_id = task.photo.blob.id
    completed_at = task.completed_at

    travel 1.hour do
      patch task_path(task), params: { task: { location: "商店街" } }
      assert_redirected_to task_path(task)
      task.reload
      assert_equal "商店街", task.location
      assert_equal blob_id, task.photo.blob.id
      assert_equal completed_at, task.completed_at
      assert_predicate task, :completed?
    end
  end

  test "replacing a photo changes only the selected same-name task" do
    first = Task.create!(title: "買い物", location: "駅前", photo: photo_upload)
    second = Task.create!(title: "買い物", location: "商店街", photo: photo_upload)
    first_blob_id = first.photo.blob.id
    second_blob_id = second.photo.blob.id

    patch task_path(first), params: { task: { photo: photo_upload, location: "自宅" } }
    assert_redirected_to task_path(first)
    first.reload
    assert_not_equal first_blob_id, first.photo.blob.id
    assert_equal second_blob_id, second.reload.photo.blob.id
    [ [ first, "自宅" ], [ second, "商店街" ] ].each do |task, location|
      get task_path(task, from: "history", q: "買い物")
      assert_selected_photo task
      assert_location location
    end
  end

  test "invalid photo returns an input error and preserves the existing attachment" do
    task = Task.create!(title: "買い物", location: "駅前", photo: photo_upload)
    blob_id = task.photo.blob.id
    patch task_path(task), params: { task: {
      photo: fixture_file_upload("not_photo.txt", "text/plain"), location: "自宅"
    } }
    assert_response :unprocessable_entity
    assert_select "[role=alert]", text: /写真はJPEG・PNG・WebP形式/
    assert_equal "駅前", task.reload.location
    assert_equal blob_id, task.photo.blob.id
  end

  test "a title error with a new photo renders the form without saving" do
    assert_no_difference "Task.count" do
      post tasks_path, params: { task: { title: "", location: "駅前", photo: photo_upload } }
    end
    assert_response :unprocessable_entity
    assert_select "[role=alert]", text: /タスク名/
    assert_select "input[name='task[location]'][value='駅前']"
    assert_select "input[type=file][name='task[photo]']"
  end

  test "a photo over 5MB and a location over 255 characters are rejected" do
    task = Task.new(title: "買い物", location: "あ" * 256, photo: photo_upload)
    task.photo.blob.byte_size = Task::MAX_PHOTO_SIZE + 1
    assert_not task.valid?
    assert_includes task.errors[:photo], "は5MB以下のファイルを選んでください"
    assert_includes task.errors[:location], "は255文字以内で入力してください"
  end

  private

  def photo_upload
    fixture_file_upload("photo.png", "image/png")
  end

  def assert_selected_photo(task)
    image = assert_select("img.task-photo", count: 1).first
    assert_equal rails_blob_path(task.photo, only_path: true), URI.parse(image["src"]).path
    assert_equal "#{task.title}の写真", image["alt"]
  end

  def assert_location(value)
    term = assert_select("dt", text: "場所", count: 1).first
    assert_equal value, term.next_element.text.strip
  end
end
