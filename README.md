# 老人・物忘れ激しい人向けToDoアプリ

ソフトウェア開発演習 第7回 基本設計書

- チーム番号：チーム02
- メンバー：渡会亮太、新堀裕一郎

## 課題
- **選んだ課題**：老人や物忘れが激しい人がその日のやることを忘れる
- **誰の課題か**：老人、物忘れが激しい人
- **なぜこの課題を選んだか**：買い物をするときに紙に書いている人がいるが履歴を残せたら後から振り返れて効率的だと思ったから

## 0. 考えを整理する3つの問い
- **開発目的**：その時やった事を情報として残す
- **想定ユーザ**：老人、物忘れが激しい人
- **機能**：履歴に時間を表示する、優先度、検索機能、通知

## 1. ユーザーストーリー
- ストーリー1：課題の時間を忘れたときに確認したい
- ストーリー2：買い物する時に履歴を残したい

## 2. 画面イメージ（ワイヤーフレーム）

![ホームの画面イメージ](Top.png)

![履歴詳細画面イメージ](History.png)

![予定を追加の画面イメージ](NewForm.png)

![設定の画面イメージ](Config.png)

![履歴の画面イメージ](HistoryHome.png)

![タスク詳細の画面イメージ](tsk.png)

## 3. ページ遷移図

第7回時点で想定した画面と操作を示します。

```mermaid
flowchart LR
    Top[ホーム画面]

    Top --> Settings[設定画面]
    Settings -->|戻る| Top

    Top --> Search[検索画面]
    Search --> SearchResult[検索結果]
    SearchResult --> TaskDetail[タスク詳細画面]

    Top -->|タスクを押す| TaskDetail
    TaskDetail -->|戻る| Top
    TaskDetail -->|できた| Complete[タスク完了]
    Complete --> Top

    Top --> NewForm[予定追加画面]
    NewForm -->|追加| Saved[予定追加完了]
    Saved --> Top
    NewForm -->|戻る| Top

    Top --> History[履歴画面]
    History -->|タスクを押す| HistoryDetail[履歴詳細画面]
    HistoryDetail -->|戻る| History
    History -->|戻る| Top
```

## 4. データモデル（ER図）

以下は第7回の設計時点で想定したデータ構成です。写真・場所・通知は設計に含まれます。第13回では写真1枚（Active Storage）と場所（tasks.location）の保存欄を追加し、通知は未実装です。

```mermaid
erDiagram
  TASK {
    int task_id PK
    string title
    datetime scheduled_at
    string memo
    string location
    boolean is_priority
    string notification_type
    string status
    datetime completed_at
  }

  TASK_PHOTO {
    int photo_id PK
    int task_id FK
    string image_path
  }

  SETTINGS {
    int settings_id PK
    string font_size
  }

  TASK ||--o{ TASK_PHOTO : "写真を添付"
```

## 5. 開発着手の許可基準に対する自己チェック
- [x] 課題の具体性：身近な実在のペインに基づいているか？
- [x] 連動性：ユーザーストーリーと画面・データモデルが破綻なく繋がっているか？
- [x] ボリュームの妥当性：第14回までに2名で作りきれる規模感か？

## 6. 第13回：写真・場所（Issue #33・新堀担当）

- 予定追加・編集で写真1枚と場所を任意登録できます。場所は255文字以内、写真はJPEG・PNG・WebPの5MB以下です。
- 編集で写真を選び直さなければ既存の写真を保持し、選び直せば差し替えます。場所は空欄にして保存すると未設定に戻せます。
- 写真のアップロードは保存が成功したときに確定します。入力エラーで戻った場合、写真は選び直してください。
- 写真・場所の編集で、状態や完了日時は変わりません。
- 写真は既存のDiskサービスで保存します。開発・本番では `storage/` のファイルもDBとあわせて保持してください。

### 履歴詳細との結合

渡会さんが担当する履歴詳細の `<dl>` 内で、メモの下・状態の上に次を配置します。タスクIDから取得した `@task` を渡してください。

```erb
<%= render "histories/photo_location", task: @task %>
```

履歴詳細は `app/views/histories/_photo_location.html.erb` を呼び出します。この部品が、受け取ったローカル変数 `task` を `app/views/tasks/_photo_location.html.erb` の共通表示部品へ渡します。通常のタスク詳細も共通表示部品を使います。

画像の表示幅は `app/assets/stylesheets/task_photo.css` で定義しています。未登録時は「写真なし」「未設定」を表示します。

履歴専用の詳細画面・遷移・検索語の保持・完了日時の表示は渡会さんの担当です。この変更では履歴のルートやコントローラーは変更しません。

### 導入と確認

```sh
bin/rails db:migrate
bin/rails test
```

`active_storage:install` の再実行は不要です。必要な3テーブルと場所カラムのマイグレーションを含めています。

操作確認：同名の予定を2件作り、別々の写真と場所を登録→編集で写真保持・差し替えを確認→完了→履歴で検索→それぞれの詳細を開いて写真・場所・完了時刻を確認→戻ると同じ検索結果が残ることを確認します。履歴詳細での確認は渡会さん側との結合後に行います。
