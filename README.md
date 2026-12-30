# open_jtalk_elixir

[![Hex version](https://img.shields.io/hexpm/v/open_jtalk_elixir.svg "Hex version")](https://hex.pm/packages/open_jtalk_elixir)
[![CI](https://github.com/piyopiyoex/open_jtalk_elixir/actions/workflows/ci.yml/badge.svg)](https://github.com/piyopiyoex/open_jtalk_elixir/actions/workflows/ci.yml)

[![Run in Livebook](https://livebook.dev/badge/v1/blue.svg)](https://livebook.dev/run?url=https%3A%2F%2Fgithub.com%2Fpiyopiyoex%2Fopen_jtalk_elixir%2Fblob%2Fmain%2Fnotebooks%2Fgetting-started.md)

<!-- MODULEDOC -->

Japanese text-to-speech for Elixir, powered by [Open JTalk](http://open-jtalk.sourceforge.net/).

```elixir
OpenJTalk.say("こんにちは")
```

<!-- MODULEDOC -->

## Why this package?

- A small Elixir API for speech playback and WAV generation
- Automatic native builds with pinned, verified Open JTalk dependencies
- Support for Linux, macOS, and Nerves

## Installation

Add `open_jtalk_elixir` to your dependencies:

```elixir
def deps do
  [
    {:open_jtalk_elixir, "~> 0.4"}
  ]
end
```

Then fetch dependencies and compile:

```bash
mix deps.get
mix compile
```

The first compile builds the required native components and may download
verified source and runtime assets. See [Building](docs/building.md) for system
requirements and the complete build flow.

## Quick start

合成には空白だけの文字列を除く UTF-8 の 1 行を渡します。改行、NUL、不正な UTF-8 は `{:error, :invalid_text}`、1022 バイト超または印字可能な ASCII を 1 文字 3 バイトと数えて 1023 バイト超の場合は `{:error, :text_too_long}` を返します。長文は文ごとに分けてください。

Speak text through an available system audio player:

```elixir
:ok = OpenJTalk.say("こんにちは")
```

Generate WAV data in memory:

```elixir
{:ok, wav} = OpenJTalk.to_wav_binary("こんにちは")
```

Write a WAV file:

```elixir
{:ok, path} = OpenJTalk.to_wav_file("こんにちは", out: "/tmp/greeting.wav")
```

`say/2` uses `aplay`, `paplay`, `afplay`, or SoX `play`, depending on what is
available on the system.

## Main API

| Function | Purpose |
| --- | --- |
| `OpenJTalk.say/2` | Synthesize and play speech |
| `OpenJTalk.to_wav_binary/2` | Return synthesized RIFF/WAV bytes |
| `OpenJTalk.to_wav_file/2` | Write synthesized speech to a WAV file |
| `OpenJTalk.play_wav_binary/2` | Play existing WAV data |
| `OpenJTalk.play_wav_file/2` | Play an existing WAV file |
| `OpenJTalk.Wav.concat_binaries/1` | Concatenate compatible WAV binaries |
| `OpenJTalk.Wav.concat_files/1` | Concatenate compatible WAV files |

Compatible WAV data can be joined without re-encoding:

```elixir
{:ok, a} = OpenJTalk.to_wav_binary("一つ目")
{:ok, b} = OpenJTalk.to_wav_binary("二つ目")
{:ok, merged} = OpenJTalk.Wav.concat_binaries([a, b])
```

## Common options

```elixir
OpenJTalk.say("こんにちは", rate: 1.1, pitch_shift: 2, gain: 1)
```

| Option | Meaning | Default |
| --- | --- | --- |
| `:rate` | Speaking speed, clamped to `0.5..2.0` | `1.0` |
| `:pitch_shift` | Semitone shift, clamped to `-24..24` | `0` |
| `:timbre` | Voice-color offset, clamped to `-0.8..0.8` | `0.0` |
| `:gain` | Output gain in dB, clamped to `-20..20` | `0` |

See the [`OpenJTalk` module documentation](https://hexdocs.pm/open_jtalk_elixir/OpenJTalk.html)
for all options, asset-resolution rules, and runtime errors.

## Nerves

Nerves is a supported build path. In common cases, add the dependency and
compile normally for the selected `MIX_TARGET`.

The bundled dictionary is about 103 MB uncompressed, so firmware size deserves
an explicit decision. See [Using with Nerves](docs/nerves.md) for build behavior,
audio requirements, and external asset configuration.

## Supported platforms and requirements

| Build | CI coverage |
| --- | --- |
| Linux x86_64 | Host build and tests |
| Linux aarch64 | Host build and tests |
| macOS 14 arm64 | Host build and tests |
| Nerves RPi 4 aarch64 | Cross-compilation |

The project supports Elixir 1.15 and later. Native compilation requires a C/C++
toolchain, `make`, `curl`, `tar`, and `unzip`. A Hex installation normally
needs outbound HTTPS access during its first build, but a pre-populated,
SHA-256-verified vendor cache supports builds without outbound access. See
[Building](docs/building.md) for details.

## Documentation

- [HexDocs API reference](https://hexdocs.pm/open_jtalk_elixir)
- [`OpenJTalk` module documentation](https://hexdocs.pm/open_jtalk_elixir/OpenJTalk.html)
- [Building and development](docs/building.md)
- [Using with Nerves](docs/nerves.md)
- [Architecture Decision Records](https://github.com/piyopiyoex/open_jtalk_elixir/tree/main/docs/adr)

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
