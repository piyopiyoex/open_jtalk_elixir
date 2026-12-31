# Changelog

## Unreleased

## v0.5.0

### 更新時の注意点

- 合成には空白以外の文字を含む UTF-8 のテキストを 1 行ずつ渡してください。改行や NUL を含む入力、空白のみの入力、不正な UTF-8 には `{:error, :invalid_text}` を返します。
- 入力が 1022 バイトを超える場合、または印字可能な ASCII 文字を全角に換算して 1023 バイトを超える場合は `{:error, :text_too_long}` を返します。長文は文ごとに分けてください。
- `to_wav_file/2` は出力先と同じディレクトリで WAV を検証してからファイルを置き換えます。ディレクトリへの書き込み権限が必要です。既存ファイルの権限は引き継ぎません。シンボリックリンクなど通常ファイル以外には `{:error, :invalid_destination}` を返します。

### ライセンス

- コードは Apache-2.0 を維持し、文書を CC-BY-4.0、簡単な設定を CC0-1.0 に区分しました。上流の表示とファイルごとの情報を Hex パッケージに同梱します。

### 合成と再生

- MuonTrap 1.6 以降の 1 系に加えて 2 系も利用できるようにしました。
- 再生には全モードで一時ファイルを使い、合成済みのファイルを再利用します。
- WAV 結合時に不正な形式と端数フレームを拒否します。
- Open JTalk 同梱の MeCab を使用し、外部 MeCab の取得と `OPENJTALK_MECAB_URLS` を廃止しました。

### ネイティブビルドと配布

- CLI のビルドでは辞書の生成を省略し、クロスコンパイル時にターゲット用のコマンドをホストで実行しないようにしました。
- 上流アーカイブはパッケージ内、`OPENJTALK_VENDOR_CACHE`、ダウンロード候補の順に探し、SHA-256 を照合します。
- Open JTalk と HTS Engine の取得先に Debian を追加しました。ミラーやアーカイブごとの URL も指定できます。
- アセットを同梱しない場合は辞書と音声モデルの取得を省略します。初回ビルドで GNU Savannah への接続が不要になりました。

### ドキュメント

- README、公開 API 文書、各種ガイドを日本語に統一しました。`:timbre` の実効範囲を -0.55〜0.45 に訂正しました。声質の調整方法に変更はありません。

## v0.4.0

This release tightens runtime contracts, hardens WAV handling and native
builds, and reorganizes the documentation around a simpler newcomer path.

### Runtime behavior

- Validate options in the context of each public function. In particular,
  `:out` is accepted only by `OpenJTalk.to_wav_file/2`.
- Require positive timeouts and reject invalid option value types consistently.
- Keep synthesis and playback options separated inside `OpenJTalk.say/2`.
- Route audio-player commands through the shared command boundary for
  consistent timeout and error handling.

### WAV correctness

- Reject mismatched RIFF sizes, truncated chunks, malformed format extensions,
  and missing odd-byte chunk padding.

### Native builds and packaging

- Pin and SHA-256 verify every downloaded source and runtime asset before use.
- Download vendor inputs atomically and reject invalid cached archives.
- Rebuild native outputs when relevant scripts, archives, or configuration
  inputs change.
- Expand CI coverage for supported host platforms, Nerves cross-compilation,
  and the unpacked Hex package.

### Documentation

- Add focused build and Nerves guides to HexDocs and the Hex package.
- Document runtime errors, asset resolution, and function-specific options in
  the `OpenJTalk` module documentation.
- Record the implemented architecture in ADRs and add a maintainer release
  checklist.
- Restructure the top-level README around installation and first use.

## v0.3.1

This patch release contains no public API changes and focuses on WAV
correctness, maintainability, and project tooling.

### Fixes

- Handle padding after odd-sized RIFF chunks when parsing WAV files.
- Pad odd-sized concatenated WAV data so the resulting RIFF size remains valid.

### Improvements

- Centralize shared option validation and command execution helpers.
- Improve option types, playback documentation, and internal helper reuse.
- Add introductory Livebook notebooks and document the native build layout.
- Update Credo for Elixir 1.20 compatibility and strengthen CI with ShellCheck
  and warnings-as-errors compilation.

## v0.3.0

### Breaking changes

- Renamed functions for clarity:
  - `OpenJTalk.to_wav/2` → `OpenJTalk.to_wav_file/2`
  - `OpenJTalk.to_binary/2` → `OpenJTalk.to_wav_binary/2`

### New

- **WAV concatenation**
  - `OpenJTalk.Wav.concat_binaries/1`
  - `OpenJTalk.Wav.concat_files/1`

- **Playback options**
  - `:playback_mode` (`:auto | :stdin | :file`) for `say/2`, `play_wav_binary/2`, and `play_wav_file/2`
  - `OpenJTalk.play_wav_binary/2` — play in-memory WAV bytes directly

### Improvements

- Safer, stricter option validation with `OpenJTalk.validate_options!/1`
- Better error messages for invalid options and timeouts

### Quick upgrade examples

```elixir
{:ok, path} = OpenJTalk.to_wav_file("こんにちは", out: "/tmp/x.wav")
{:ok, wav} = OpenJTalk.to_wav_binary("こんにちは")
:ok = OpenJTalk.say("こんにちは", playback_mode: :auto)
{:ok, merged} = OpenJTalk.Wav.concat_binaries([a, b, c])
```

## v0.2.2

### Highlights

- More robust process execution: `OpenJTalk.Runner` now uses MuonTrap for spawning the `open_jtalk` CLI. This improves timeout handling and process cleanup (useful on Nerves and in supervision trees).

### Changes

- Replace `System.cmd/3` + manual Task/timeout with `MuonTrap.cmd/3` in `OpenJTalk.Runner`.
- Add runtime dependency: `{:muontrap, "~> 1.6"}`.

### Notes

- No API changes. Existing calls (`OpenJTalk.to_wav/2`, `to_binary/2`, `say/2`) are unaffected.
- Builds may compile a tiny native component from MuonTrap (handled automatically).
- Recommended for Nerves users: better handling of timeouts and zombie prevention under constrained environments.

## v0.2.1

No user-visible or API changes. All updates are internal/maintenance to make builds more robust.

### Build system

- Unified script now handles vendor extraction and triplet guarding.
- Triplet change auto-purges `_build/**/obj` to avoid cross-contamination.
- Inject repo-local `config.sub`/`config.guess` into vendor trees.
- Replace `mecab/Makefile.in` stub with a tiny `configure` patch (fixes `config.status` with external MeCab).
- Streamlined installers:
  - Dictionary: extract to `priv/dictionary` (unwrap `open_jtalk_dic_*` if present).
  - Voice: stream `mei_normal.htsvoice` directly from the zip.
- Centralized RPATH: `$ORIGIN/../lib` (Linux), `@loader_path/../lib` (macOS).

## v0.2.0

### Highlights

- **Simpler build**: consolidated native build into one script; removed configure “stamp”.
- **Assets bundled by default**: dictionary + Mei voice now bundled into `priv/` unless opted out.
- **Wider platform support**: host builds verified on Linux x86_64, Linux aarch64, and macOS 14 (arm64).
- **Cross-compile**: tested `MIX_TARGET=rpi4` (aarch64/Nerves).
- **Better triplet detection**: inject modern `config.sub/config.guess` to fix errors like
  `arm64-apple-darwin… not recognized`.

### Breaking / Migration

- Env vars renamed:
  - `FULL_STATIC` → `OPENJTALK_FULL_STATIC`
  - `BUNDLE_ASSETS` → `OPENJTALK_BUNDLE_ASSETS`
- If you previously relied on assets **not** being bundled, set `OPENJTALK_BUNDLE_ASSETS=0`.

## v0.1.0

Initial release
