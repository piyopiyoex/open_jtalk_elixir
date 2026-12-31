# Nerves での利用

`open_jtalk_elixir` は Nerves のクロスコンパイルに対応します。選択したターゲットのツールチェーンでビルドし、実行に必要なファイルを依存パッケージの `priv/` 以下に配置します。

## クイックスタート

```bash
export MIX_TARGET=rpi4
mix deps.get
mix compile
mix firmware
```

実機の IEx で実行します。

```elixir
{:ok, info} = OpenJTalk.info()
:ok = OpenJTalk.say("こんにちは")
```

## ターゲットビルド

`MIX_TARGET` を設定すると、次のようにビルドします。

- ターゲットツールチェーンの `CC`、`CXX`、`AR`、`RANLIB`、`STRIP` を使用する
- ネイティブ成果物をターゲットトリプレットごとに分ける
- 既定で完全静的リンクを要求する
- 既定で辞書と音声モデルを同梱する

完全静的リンクの可否は、ツールチェーンが提供するライブラリに依存します。動的リンクが必要で、実行に必要な共有ライブラリがシステムにある場合は `OPENJTALK_FULL_STATIC=0` を設定します。

## 音声再生

`OpenJTalk.say/2` には対応するシステムの音声プレーヤーが必要です。ALSA で再生する Nerves イメージでは、通常 `aplay` を使用します。

対応プレーヤーがない場合は、`OpenJTalk.to_wav_binary/2` または `OpenJTalk.to_wav_file/2` で WAV を生成し、アプリケーションの再生処理に渡します。

## ファームウェアサイズ

展開後のおおよそのサイズです。

| 構成要素 | サイズ |
| --- | ---: |
| Open JTalk 辞書 | 103 MB |
| Mei 音声モデル | 2.2 MB |
| Open JTalk CLI | 2.4 MB |

ファームウェアサイズを抑えるには、アセットの同梱を無効にします。

```bash
MIX_TARGET=rpi4 OPENJTALK_BUNDLE_ASSETS=0 mix deps.compile open_jtalk_elixir
```

この設定では辞書と MMDAgent のアーカイブを取得せず、ビルドに必要なネイティブソースアーカイブは 2 件になります。ネットワーク接続に制限がある場合は、[ローカルキャッシュとオフラインビルド](building.md#ローカルキャッシュとオフラインビルド)の手順で検証可能なキャッシュを用意します。

辞書と音声モデルを `/data` などに別途配置し、実行時のパスを設定します。

```elixir
System.put_env("OPENJTALK_CLI", "/data/open_jtalk/bin/open_jtalk")
System.put_env("OPENJTALK_DICTIONARY_DIR", "/data/open_jtalk/dic")
System.put_env("OPENJTALK_VOICE", "/data/open_jtalk/voices/mei_normal.htsvoice")

OpenJTalk.Assets.reset_cache()
```

同梱の実行ファイルを使う場合は `OPENJTALK_CLI` の設定を省略します。永続ストレージへのアセット配置は、利用するアプリケーション側で行います。

## 検証範囲

CI では Raspberry Pi 4 向けの aarch64 実行ファイルをクロスコンパイルし、対象アーキテクチャを確認します。新しい Nerves ターゲットを追加する場合は、実機で合成と再生も確認します。

ネイティブビルドの詳細は[ビルドガイド](building.md)、アセットの検索順は [OpenJTalk のモジュール文書](https://hexdocs.pm/open_jtalk_elixir/OpenJTalk.html#module-runtime-assets)を参照してください。
