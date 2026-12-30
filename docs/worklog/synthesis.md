# ホストと Nerves 実機での音声合成の検証

## Linux ホスト

Linux x86_64、Elixir 1.19.5、OTP 28 で確認しました。

変更前の abd57e5 では「こんにちは」と「こんにちは」に改行と「さようなら」を続けた入力で、同じ 111,884 バイトの WAV が生成されました。
また、出力先に `/dev/null/nonexistent.wav` を指定しても成功を返しました。

変更後は外部 MeCab をビルドせず、空のビルドディレクトリから合成テストを実行しました。
複数行入力と存在しない出力ディレクトリの回帰テストは [OpenJTalkTest](../../test/open_jtalk_test.exs) にあります。
この時点では音声出力と Nerves 実機での動作は未確認でした。

## SHARP Brain PW-SH6 向けの検証

2026-12-31（日本時間）に Linux x86_64 で `OPENJTALK_AUDIO_TESTS=1 just check` を実行し、再生を含む 46 件が成功しました。音の聞き取りは未確認です。

SHARP Brain 用の ARM ツールチェーンでビルドすると、従来は CLI の生成後にホスト上で ARM 用の `mecab-dict-index` を実行し、`Exec format error` が出てもビルドが成功扱いになりました。
辞書を生成するサブディレクトリを対象から外した後は、このエラーがなく、静的リンクした ARM EABI5 の CLI が生成されました。

実機ではファームウェアを書き換えず、`ebin` と `priv` を一時配置しました。
CLI、`sys.dic`、Mei の SHA-256 がホストと一致し、`OpenJTalk.info/0` で各パスと `/usr/bin/aplay` を確認しました。
「こんにちは」の合成と再生を続けて呼ぶテストの結果が返る前に USB 接続が切れました。切断原因、実機での合成結果、再生結果は未確認です。

再接続後に検証用の一時ファイルを削除しました。合成と再生は再試行していません。

## Raspberry Pi 4 Model B での合成と再生

2026-12-31 にコミット `0dde52f` を検証しました。外付けスピーカーで `OpenJTalk.say/2` の音声がはっきり聞こえることを確認しました。

- Nerves 上の Elixir 1.20.2、ERTS 17.1.1、MuonTrap 1.6.1
- Nerves の aarch64 用ツールチェーン 15.3.0 で静的リンクした Open JTalk、標準辞書、Mei
- ALSA の `bcm2835 Headphones`（card 0、device 0）と `aplay`

ファームウェアは書き換えず、クロスビルドしたライブラリの `ebin` と `priv` を一時配置し、別の BEAM で実行しました。CLI、`sys.dic`、音声モデルの SHA-256 はホストと一致しました。検証後に一時ファイルを削除しました。

### 再現手順

スピーカーの USB ケーブルは給電用です。音声ケーブルを Pi の 3.5 mm 端子につなぎ、スピーカーの音量を控えめにします。
[ライブラリを組み込んだ Nerves 環境](../nerves.md)の IEx では次の手順で確認できます。

```elixir
{:ok, info} = OpenJTalk.info()
IO.inspect(info.audio_player)
IO.inspect(File.read!("/proc/asound/cards"))

{:ok, wav} = OpenJTalk.to_wav_binary("こんにちは。音声のテストです。", gain: -10)
IO.inspect(byte_size(wav))

:ok = OpenJTalk.say("こんにちは。スピーカーのテストです。", [])
```

合成は 1 回の計測で約 0.67 秒かかり、253,964 バイトの WAV（48 kHz、16 bit、モノラル）が生成されました。
再生時には `/proc/asound/card0/pcm0p/sub0/status` が `RUNNING` になり、合成から再生終了まで約 3.59 秒で `:ok` が返りました。

最初は再生コマンドが成功してもスピーカーから音が聞こえませんでした。イヤホンに替え、左右別々に合成音声を配置したステレオデータを `aplay` で再生し、両側で聞き取りました。スピーカーに戻して上記の `say/2` で聴取を確認しました。最初に聞こえなかった原因は特定していません。

### MuonTrap 2.1.0 での追加確認

依存関係を更新した `1d039aa` を再ビルドし、同じ実機で MuonTrap 2.1.0 が読み込まれたことを確認しました。上記の入力で約 0.67 秒、253,964 バイトの WAV が得られました。改行だけの入力では `:invalid_text`、`timeout: 1` では `{:open_jtalk_exit, :timeout, ""}` がエラー理由として返りました。この版ではスピーカーでの再生は行っていません。
