#!/bin/sh
# Xcode のビルド時に SwiftLint を実行する。未インストールなら警告だけ出してビルドは続ける。
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
if command -v swiftlint >/dev/null 2>&1; then
  cd "$SRCROOT" && swiftlint lint --quiet
else
  echo "warning: SwiftLint が見つかりません（brew install swiftlint）"
fi
