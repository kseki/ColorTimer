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
make test          # ユニットテスト
make format        # swift-format で整形し、SwiftLint の自動修正をかける
make lint          # swift-format と SwiftLint を strict で検査
make check         # lint + test
open build/Build/Products/Debug/ColorTimer.app
```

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
