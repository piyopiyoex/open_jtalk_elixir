# open_jtalk_elixir

[![Hex version](https://img.shields.io/hexpm/v/open_jtalk_elixir.svg "Hex version")](https://hex.pm/packages/open_jtalk_elixir)
[![CI](https://github.com/piyopiyoex/open_jtalk_elixir/actions/workflows/ci.yml/badge.svg)](https://github.com/piyopiyoex/open_jtalk_elixir/actions/workflows/ci.yml)

[![Run in Livebook](https://livebook.dev/badge/v1/blue.svg)](https://livebook.dev/run?url=https%3A%2F%2Fgithub.com%2Fpiyopiyoex%2Fopen_jtalk_elixir%2Fblob%2Fmain%2Fnotebooks%2Fgetting-started.md)

<!-- MODULEDOC -->

Elixir から [Open JTalk](http://open-jtalk.sourceforge.net/) を使って日本語音声を合成します。

```elixir
OpenJTalk.say("こんにちは")
```

<!-- MODULEDOC -->

## 特長

- 音声再生と WAV 生成のためのシンプルな Elixir API
- バージョンを固定し、検証した依存関係から Open JTalk を自動でビルド
- Linux、macOS、Nerves に対応

## インストール

依存関係に `open_jtalk_elixir` を追加します。

```elixir
def deps do
  [
    {:open_jtalk_elixir, "~> 0.5"}
  ]
end
```

依存関係を取得し、コンパイルします。

```bash
mix deps.get
mix compile
```

初回のコンパイルでは、必要なネイティブコンポーネントをビルドします。ソースや実行時アセットをダウンロードする場合は、使用前に検証します。必要なツールと手順は[ビルドガイド](docs/building.md)を参照してください。

## クイックスタート

合成には空白だけの文字列を除く UTF-8 の 1 行を渡します。改行、NUL、不正な UTF-8 は `{:error, :invalid_text}`、1022 バイト超または印字可能な ASCII を 1 文字 3 バイトと数えて 1023 バイト超の場合は `{:error, :text_too_long}` を返します。長文は文ごとに分けてください。

システムの音声プレーヤーで読み上げます。

```elixir
:ok = OpenJTalk.say("こんにちは")
```

WAV データをバイナリで取得します。

```elixir
{:ok, wav} = OpenJTalk.to_wav_binary("こんにちは")
```

WAV ファイルに書き出します。

```elixir
{:ok, path} = OpenJTalk.to_wav_file("こんにちは", out: "/tmp/greeting.wav")
```

`say/2` はシステムで利用可能な `aplay`、`paplay`、`afplay`、SoX の `play` のいずれかを使います。

## 主な API

| 関数 | 用途 |
| --- | --- |
| `OpenJTalk.say/2` | 音声を合成して再生する |
| `OpenJTalk.to_wav_binary/2` | 合成した音声を RIFF/WAV バイナリで返す |
| `OpenJTalk.to_wav_file/2` | 合成した音声を WAV ファイルに書き出す |
| `OpenJTalk.play_wav_binary/2` | WAV バイナリを再生する |
| `OpenJTalk.play_wav_file/2` | WAV ファイルを再生する |
| `OpenJTalk.Wav.concat_binaries/1` | 互換性のある WAV バイナリを結合する |
| `OpenJTalk.Wav.concat_files/1` | 互換性のある WAV ファイルを結合する |

互換性のある WAV データは再エンコードせずに結合できます。

```elixir
{:ok, a} = OpenJTalk.to_wav_binary("一つ目")
{:ok, b} = OpenJTalk.to_wav_binary("二つ目")
{:ok, merged} = OpenJTalk.Wav.concat_binaries([a, b])
```

## 主なオプション

```elixir
OpenJTalk.say("こんにちは", rate: 1.1, pitch_shift: 2, gain: 1)
```

| オプション | 内容 | 既定値 |
| --- | --- | --- |
| `:rate` | 読み上げ速度。範囲は `0.5..2.0` | `1.0` |
| `:pitch_shift` | 半音単位の音程調整。範囲は `-24..24` | `0` |
| `:timbre` | 声質の補正量。実効範囲は -0.55〜0.45 | `0.0` |
| `:gain` | dB 単位の出力ゲイン。範囲は `-20..20` | `0` |

範囲外の値は上下限に丸めます。すべてのオプション、アセットの検索順、実行時エラーについては [OpenJTalk のモジュール文書](https://hexdocs.pm/open_jtalk_elixir/OpenJTalk.html)を参照してください。

## Nerves

通常は依存関係に追加し、使用する `MIX_TARGET` を指定してコンパイルします。

同梱辞書は展開すると約 103 MB です。ビルド時の動作、再生に必要なもの、辞書や音声モデルを別途配置する方法は [Nerves での利用](docs/nerves.md)を参照してください。

## 対応環境と必要なツール

| ビルド環境 | CI の確認範囲 |
| --- | --- |
| Linux x86_64 | ホストビルドとテスト |
| Linux aarch64 | ホストビルドとテスト |
| macOS 15 arm64 | ホストビルドとテスト |
| Nerves RPi 4 aarch64 | クロスコンパイル |

Elixir 1.15 以降に対応します。ネイティブビルドには C/C++ ツールチェーン、`make`、`curl`、`tar`、`unzip` が必要です。Hex から導入した場合、初回ビルドでは通常 HTTPS 接続が必要です。SHA-256 で検証できるアーカイブを事前にキャッシュすると、オフラインでビルドできます。詳細は[ビルドガイド](docs/building.md)を参照してください。

## ドキュメント

- [HexDocs API リファレンス](https://hexdocs.pm/open_jtalk_elixir)
- [OpenJTalk モジュール文書](https://hexdocs.pm/open_jtalk_elixir/OpenJTalk.html)
- [ビルドと開発](docs/building.md)
- [Nerves での利用](docs/nerves.md)
- [設計判断記録](https://github.com/piyopiyoex/open_jtalk_elixir/tree/main/docs/adr)

## ライセンス

本プロジェクトのプログラムは [Apache-2.0](https://github.com/piyopiyoex/open_jtalk_elixir/blob/main/LICENSES/Apache-2.0.txt)、文書とノートブックは
[CC-BY-4.0](https://github.com/piyopiyoex/open_jtalk_elixir/blob/main/LICENSES/CC-BY-4.0.txt)、簡単な設定は [CC0-1.0](https://github.com/piyopiyoex/open_jtalk_elixir/blob/main/LICENSES/CC0-1.0.txt) です。
ファイルごとの区分は [REUSE.toml](https://github.com/piyopiyoex/open_jtalk_elixir/blob/main/REUSE.toml)、著作権表示と外部コンポーネントの配布条件は
[NOTICE](https://github.com/piyopiyoex/open_jtalk_elixir/blob/main/NOTICE) と [LICENSES](https://github.com/piyopiyoex/open_jtalk_elixir/tree/main/LICENSES/) を参照してください。

Hex パッケージに含む GNU の `config.guess` と `config.sub` には、GPL-3.0-or-later と
[Autoconf の例外](https://spdx.org/licenses/Autoconf-exception-generic-3.0.html) が適用されます。
Hex パッケージには上流のソース、辞書、音声モデルのアーカイブを含めません。
標準ビルドでは HTS Voice “Mei” © Nagoya Institute of Technology
（[CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)）を使用します。
ファームウェアの配布前に[配布物の確認手順](https://github.com/piyopiyoex/open_jtalk_elixir/blob/main/docs/license-compliance.md)を参照してください。
