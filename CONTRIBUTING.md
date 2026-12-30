# 開発に参加する

[ビルド環境](docs/building.md)を用意し、`mix deps.get` で依存関係を取得します。
[開発時のチェック](docs/building.md#development-checks)を実行してください。
just があれば `just setup` と `just check` でも同じ手順を実行できます。

不具合の修正には再現テストを追加します。公開 API を変える場合は README、ExDoc、CHANGELOG を更新してください。
PR のタイトルは英語の命令形、本文は日本語で書き、[CI の確認範囲](docs/ci.md)と実機で確認した結果を区別してください。
