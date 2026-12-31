# リリースチェックリスト

`main` を基点にしたクリーンなブランチで作業します。

## 準備

1. `mix.exs` の `@version` を更新します。
2. `CHANGELOG.md` にリリースノートを追加します。
3. 依存関係と上流アーカイブの変更内容を確認します。
4. CI と同じチェックを実行します。

   ```bash
   just check-license
   mix format --check-formatted
   shellcheck -x scripts/*.sh
   MIX_ENV=lint mix compile --warnings-as-errors
   MIX_ENV=lint mix dialyzer --format short
   MIX_ENV=lint mix credo --all --strict --format=oneline
   mix test
   ```

5. 警告をエラーとしてドキュメントを生成します。

   ```bash
   MIX_ENV=docs mix docs --warnings-as-errors
   ```

## パッケージの確認

Hex に公開する内容をビルドして展開し、確認します。

```bash
MIX_ENV=docs mix hex.build
MIX_ENV=docs mix hex.build --unpack --output tmp/hex-package
```

展開したパッケージに `lib/`、`scripts/`、`Makefile`、`vendor/config/`、`LICENSES/`、`NOTICE`、`REUSE.toml` が含まれることを確認します。大きな上流アーカイブは含めません。展開したパッケージをクリーンな環境でコンパイルし、アーカイブ取得、ネイティブビルド、アセット導入を確認します。

## 公開

1. 既存のリリースコミット形式（例 `v0.4.0 release`）でバージョンと変更履歴をコミットします。
2. リリースコミットを `main` にマージし、ローカルの `main` を更新します。
3. `mix hex.user whoami` で Hex 認証を確認します。公開時は二要素認証コードの入力が必要なため、対話シェルから実行します。
4. マージ済みリリースコミットに対応する注釈付き Git タグを作成します。
5. `MIX_ENV=docs mix hex.publish` を実行し、確認前にパッケージ内容を見直します。ExDoc を使えるよう、環境を明示します。
6. パッケージとバージョン付き HexDocs ページを確認してからタグを push します。
7. タグから GitHub Release を作り、該当バージョンの `CHANGELOG.md` をリリースノートにして最新版に設定します。
8. Hex の最新版、HexDocs、GitHub Release、リリースコミットの CI 成功を確認します。
