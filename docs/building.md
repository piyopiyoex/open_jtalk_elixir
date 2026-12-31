# ビルド

通常の `mix compile` では Open JTalk の実行ファイルをビルドし、既定で辞書と音声モデルをアプリケーションの `priv/` 以下に配置します。

## 必要なもの

Elixir 1.15 以降に対応しています。ネイティブコードのコンパイルには次が必要です。

- `gcc` と `g++`、またはターゲットに対応する C/C++ ツールチェーン
- `make`
- `curl`（必要なアーカイブがすべてローカルにある場合は不要）
- `tar`
- `unzip`

macOS では Xcode Command Line Tools にコンパイラーと `make` が含まれます。

## 初回ビルドとダウンロード

Hex パッケージには上流の大きなソース・アセットアーカイブを含めません。初回コンパイルでは通常 SourceForge と Debian ミラーへの HTTPS 接続が必要です。固定版の `config.sub` と `config.guess` をパッケージに含めるため、初回ビルドで GNU Savannah へ接続する必要はありません。

ダウンロードする入力はすべてバージョンを固定し、使用前に SHA-256 ダイジェストを照合します。入力に変更がなければ、以降のビルドでは検証済みアーカイブとネイティブ成果物を再利用します。

必要なアーカイブは次の順に解決します。

1. パッケージの `vendor/` 以下にある既存ファイル
2. `OPENJTALK_VENDOR_CACHE` を設定している場合は、そのディレクトリ内の同名ファイル
3. 設定したミラー
4. アーカイブごとに設定済みの配布元 URL を指定順に確認

パッケージ内とキャッシュ内のファイルは使用前に検証します。どちらかでチェックサムが一致しない場合は直ちに失敗し、古いファイルや破損ファイルをネットワーク経由で隠しません。ダウンロード失敗またはチェックサム不一致の場合はその候補を棄却し、次の URL を試します。候補がすべて失敗した場合は、対象、キャッシュパス、試した URL、期待するダイジェストをエラーに示します。

Open JTalk と HTS Engine には SourceForge と Debian の候補を既定で設定しています。その他のアーカイブは公式配布元を使い、ミラーまたはアーカイブ別 URL リストで候補を追加できます。

## ビルドの流れ

`elixir_make` がリポジトリの `Makefile` を呼び出し、ネイティブビルドを調整します。

```text
mix compile
  -> elixir_make
  -> Makefile
  -> scripts/prepare_vendor.sh
  -> scripts/build_openjtalk.sh
  -> priv/bin/open_jtalk
```

Open JTalk 1.11（同梱の MeCab を含む）と HTS Engine API 1.10 をビルドします。
展開したソースと Autotools の生成ファイルは `_build/.../obj/vendor/` に配置し、`vendor/` にあるダウンロード済み入力と分けます。

ネイティブ成果物はターゲットトリプレットごとに分けます。トリプレットが変わると、ホストや別ターゲットのオブジェクトを再利用せず、互換性のない中間成果物を破棄します。

## ビルドオプション

| 環境変数 | 値 | 動作 |
| --- | --- | --- |
| `OPENJTALK_BUNDLE_ASSETS` | `0` または `1` | 辞書と音声モデルを同梱する。既定値は `1` |
| `OPENJTALK_FULL_STATIC` | `0` または `1` | Linux ターゲット向けの CLI に完全静的リンクを要求する |
| `OPENJTALK_VENDOR_CACHE` | ディレクトリ | ネットワークへ接続する前にローカルキャッシュの同名ファイルを探し、SHA-256 を照合する |
| `OPENJTALK_VENDOR_MIRROR_URL` | ベース URL | 既定の URL より先に `<base URL>/<archive filename>` を試す |

ホストビルドは実行ファイル相対のライブラリパスを使った動的リンクが既定です。`MIX_TARGET` を設定したビルドは完全静的リンクを既定で要求します。完全静的リンクは静的 `libstdc++` など選択したツールチェーンに依存し、Darwin ターゲットには対応しません。

### ミラーと URL リストの指定

固定バージョンやダイジェストを変えずに、社内またはプロジェクト管理のミラーを追加できます。

```bash
export OPENJTALK_VENDOR_MIRROR_URL="https://artifacts.example.com/open_jtalk_elixir/vendor-v1"
mix compile
```

より細かく制御する場合は、次の変数に空白区切りの順序付き URL リストを指定できます。

- `OPENJTALK_OPEN_JTALK_URLS`
- `OPENJTALK_HTS_ENGINE_URLS`
- `OPENJTALK_DICTIONARY_URLS`
- `OPENJTALK_VOICE_URLS`

変数を設定すると、対象アーカイブではそのリストをミラーおよび組み込み URL の代わりに使います。例を示します。

```bash
export OPENJTALK_HTS_ENGINE_URLS="https://mirror.example/hts_engine_API-1.10.tar.gz"
```

すべての候補は固定したバイト列と一致する必要があります。URL を変えても SHA-256 検証は変更・回避されません。

### ローカルキャッシュとオフラインビルド

`OPENJTALK_VENDOR_CACHE` は明示的な入力キャッシュです。次の正確なファイル名でアーカイブを配置します。

```text
open_jtalk-1.11.tar.gz
hts_engine_API-1.10.tar.gz
open_jtalk_dic_utf_8-1.11.tar.gz
MMDAgent_Example-1.8.zip
```

キャッシュのパスを指定してビルドします。

```bash
export OPENJTALK_VENDOR_CACHE="$HOME/.cache/open_jtalk_elixir"
mix compile
```

ビルドはキャッシュ内のファイルをコピーして検証するため、無条件には信頼しません。必要なファイルをすべて入れたキャッシュを使えば、外部接続なしで準備できます。`OPENJTALK_BUNDLE_ASSETS=0` の場合はネイティブソースアーカイブ 2 件だけが必要で、辞書と MMDAgent アーカイブは解決もダウンロードもしません。ビルドからキャッシュには書き込まないため、CI やプロビジョニング側で事前に用意してください。

## ビルド成果物

コンパイルすると次のファイルが配置されます。

- `priv/bin/open_jtalk`
- `priv/lib/`（共有ライブラリが必要な場合）
- `priv/dictionary/sys.dic`（アセット同梱時）
- `priv/voices/mei_normal.htsvoice`（アセット同梱時）

`_build` を削除すると生成済みのネイティブ状態が初期化されます。`mix clean` は現在のビルドに対してネイティブの clean ターゲットを呼び出します。

## 検証済みの組み合わせ

CI では次の組み合わせを確認します。

- Linux x86_64 で Elixir 1.15 / OTP 26
- Linux x86_64 と aarch64 で Elixir 1.19 / OTP 28
- macOS 15 arm64 で Elixir 1.19 / OTP 28
- Raspberry Pi 4 向け aarch64 クロスコンパイル

その他の互換性がある Elixir、OTP、OS、ターゲットでも動作する可能性はありますが、CI の対象には含まれません。

## 開発時のチェック

変更を提出する前に、CI と同じチェックを実行します。

```bash
mix format --check-formatted
shellcheck -x scripts/*.sh test/scripts/*.sh
bash test/scripts/vendor_download_test.sh
MIX_ENV=lint mix compile --warnings-as-errors
MIX_ENV=lint mix dialyzer --format short
MIX_ENV=lint mix credo --all --strict --format=oneline
mix test
```

音声再生テストは対応するシステムプレーヤーが必要なため、既定では除外します。次のコマンドで有効にします。

```bash
OPENJTALK_AUDIO_TESTS=1 mix test
```

リリース時はメンテナー向けの[リリースチェックリスト](https://github.com/piyopiyoex/open_jtalk_elixir/blob/main/RELEASE.md)に従ってください。
