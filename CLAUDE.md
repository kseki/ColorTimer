# ColorTimer

macOS メニューバー常駐の色分けカウントダウンタイマー。仕様はすべて `SPEC.md` にある。実装前に必ず読むこと。

## 技術スタック

- Swift / SwiftUI + AppKit、macOS 14 以降
- プロジェクトファイルは XcodeGen（`project.yml`）で生成する。`.xcodeproj` は手で編集しない
- 外部ライブラリは使わない（必要になったら理由を添えて相談する）

## コマンド

```sh
brew install xcodegen swiftlint   # 未インストールの場合（swift-format は Xcode に同梱）
git config core.hooksPath .githooks   # clone 後に一度だけ。コミット前に lint が走る
make generate      # project.yml から .xcodeproj を生成
make build         # Debug ビルド（ビルド時に SwiftLint も走る）
make test          # ユニットテスト（結果は build/TestResults.xcresult）
make test-only FILTER=ColorTimerTests/SetupTests   # 一部だけ実行
make coverage      # テストしてカバレッジを表示
make format        # swift-format で整形し、SwiftLint の自動修正をかける
make lint          # swift-format と SwiftLint を strict で検査
make check         # lint + test
make release VERSION=1.0.0   # 配布用の zip（ad-hoc 署名）を build/ に作る。v タグの push で CI が Releases に上げる
open build/Build/Products/Debug/ColorTimer.app
open build/Build/Products/Debug/ColorTimer.app --args -debugStartSeconds 10   # Debug ビルドのみ。起動直後に10秒タイマー開始
/usr/bin/log stream --info --predicate 'subsystem == "com.kseki.ColorTimer"'   # ログを見る（zsh では log が組み込みなのでフルパスで）
```

## テスト

- テストは Swift Testing（`import Testing`、`@Suite` / `@Test` / `#expect`）で書く。XCTest は使わない
- テストは並列かつランダム順で実行される。テスト間で状態を共有しない
- 時刻に依存するロジックは `ColorTimerTests/Support/FixedClock.swift` を使い、`now: () -> Date` を注入してテストする
- `ColorTimerTests/SetupTests.swift` は環境確認用。実際のテストが入ったら消してよい
- 色生成・セグメント計算・TimerEngine はカバレッジを高く保つ（`make coverage` で確認）

## Lint / Format

- 整形は swift-format（`.swift-format`）、バグや読みにくさの検出は SwiftLint（`.swiftlint.yml`）が担当する。役割が重なるルールは SwiftLint 側で無効にしてある
- コードを書いたら `make format` してから `make lint` を通す。警告ゼロを保つ
- ログは `print` ではなく `os.Logger` を使う

## 進め方

- `SPEC.md` の「9. 実装フェーズ」の順に、1フェーズずつ進める
- 各フェーズの終わりにビルドとテストを通し、完了条件を満たしたことを報告してから次へ進む
- 見た目や操作感の確認はユーザーが行う。確認してほしい点を具体的に伝える
- 仕様に曖昧な点や、実装上難しい点があれば、勝手に決めずに選択肢を示して確認する
- コミットはフェーズ単位で行う

## コーディング方針

- 色生成・セグメント計算・タイマー状態管理は UI から分離した純粋なロジックにし、ユニットテストを書く
- 残り時間は終了時刻（`Date`）から計算する。tick の積算はしない
- 設定値は `@AppStorage` に集約し、キー名は 1 か所に定数でまとめる
- フローティングウィンドウはフォーカスを奪わないこと（`NSPanel` + `.nonactivatingPanel`）
