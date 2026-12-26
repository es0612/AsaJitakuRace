# CLAUDE.md

## 開発ルール
- 全て日本語で回答すること
- イシュー駆動で、小さなタスクサイズでイテレーティブに進める。1 イシュー = 1 ブランチ = 1 PR を基本にする
- 案の中身と独自性は `docs/concept.md`、見た目は `docs/prototype.html` を参照する
- 各イシューの終わりにビルドとテストが通ることを確かめてからコミットする

## 技術スタック
- UI: SwiftUI
- データ: SwiftData（端末の中だけ。通信・アカウントなし）
- ViewModel: `@Observable`
- テスト: Swift Testing（`import Testing`）

## ビルドとテスト
- プロジェクトは `app/AsaJitakuRace.xcodeproj`（スキーム `AsaJitakuRace`、テストターゲット `AsaJitakuRaceTests`）。コマンドは `app/` で実行する
- 新しい `.swift` は `app/AsaJitakuRace/`（テストは `app/AsaJitakuRaceTests/`）に置けばターゲットに入る（file-system synchronized groups。pbxproj の編集は要らない）
- プロジェクトの設定は Xcode（pbxproj）が唯一の元。最初の 1 回だけ XcodeGen で作ったが、元が 2 つあると食い違うので、`project.yml` を足したり XcodeGen で作り直したりしない（2026-12-19）
- Bundle ID は `com.asapapalab.AsaJitakuRace`（テストは末尾に `Tests`）、iOS 18.0 以上、Swift 6.0、iPhone と iPad の両対応。ほかの自作アプリと形をそろえてあるので、変えるときは理由を PR に書く（2026-12-19）
- destination はシミュレータの UDID で指定する。他のセッションが使っていることがあるので、先に `pgrep -fl xcodebuild` と `xcrun simctl list devices booted` を見て、`xcrun simctl list devices available` から使われていない iPhone を 1 台選ぶ

```bash
cd app
xcodebuild build -scheme AsaJitakuRace -destination 'platform=iOS Simulator,id=<UDID>' -derivedDataPath ../build/DerivedData
xcodebuild test -scheme AsaJitakuRace -destination 'platform=iOS Simulator,id=<UDID>' -derivedDataPath ../build/DerivedData -resultBundlePath ../build/test.xcresult
xcrun xcresulttool get test-results summary --path ../build/test.xcresult
```

- テストが通ったかは `** TEST SUCCEEDED **` に加えて、summary の `totalTestCount` が 0 でないことで確かめる（0 件でも SUCCEEDED になることがある）。同じパスに xcresult が残っていると失敗するので、走らせる前に `rm -rf ../build/test.xcresult`
- 2026-12-19 に Xcode 26.6・iPhone 17（iOS 26.0 シミュレータ）で build / test（1 件）が通った

## テスト方針（TDD）
- Red → Green → Refactor。まず失敗するユニットテストを 1 つ書き、通す最小のコードを書き、整える
- 時刻（「あと何分」「何時にゴール」）は `Date()` を直接読まず、時計を外から渡してテストで固定できるようにする
- ViewModel・計算（進み具合・順位・残り時間）はユニットテストで守る。View の見た目はシミュレータで確かめ、PR に確認項目を書く

## 子ども向けの注意
- 子どもが触る画面は、大きな文字・大きなタップ領域・ひらがな中心
- 広告・外部リンク・課金の入口は子どもの画面に出さない（入れるなら保護者用の画面の奥）
