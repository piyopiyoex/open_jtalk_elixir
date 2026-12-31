# OpenJTalk 入門

```elixir
Mix.install([
  {:open_jtalk_elixir, "~> 0.5"},
  {:kino, "~> 0.17.0"}
])
```

## 概要

`open_jtalk_elixir` は日本語音声合成エンジン [Open JTalk](https://open-jtalk.sp.nitech.ac.jp/) の Elixir ラッパーです。このノートブックでは、読み上げ、WAV ファイルへの保存、声の調整、WAV の結合を試します。

再生には macOS の `afplay`、Linux の `aplay` または `paplay`、SoX の `play` のいずれかが必要です。

## 再生を確認する

```elixir
OpenJTalk.say("元氣ですか、元氣があればなんでもできる")
```

音声が聞こえれば、システムのプレーヤーで再生できています。

## WAV ファイルに保存する

後で再生したり共有したりする場合は、合成した音声を WAV ファイルに保存します。

```elixir
{:ok, path} = OpenJTalk.to_wav_file("ファイルに保存します。", out: "/tmp/hello.wav")
:ok = OpenJTalk.play_wav_file(path)
path
```

保存したファイルは、音声プレーヤーや音声編集ソフトで開けます。

## WAV をバイナリで取得して再生する

ファイルとして保存する必要がない場合は、WAV データをバイナリで受け取れます。

```elixir
{:ok, wav} = OpenJTalk.to_wav_binary("メモリー上のWAVを再生します。")
:ok = OpenJTalk.play_wav_binary(wav)
byte_size(wav)
```

取得したデータは別の処理へ渡すことも、一時的にメモリに保持することもできます。

## 声を調整する

合成時に読み上げ速度、音程、声質、出力ゲインを指定できます。

```elixir
{:ok, wav} = OpenJTalk.to_wav_binary("少しゆっくり、低めの声で。", rate: 0.8, pitch_shift: -5)
OpenJTalk.play_wav_binary(wav)
```

- `:rate` は読み上げ速度（0.5〜2.0）
- `:pitch_shift` は半音単位の音程調整（−24〜24）
- `:timbre` は声質の補正量（実効範囲は -0.55〜0.45）
- `:gain` は dB 単位の出力ゲイン（−20〜20）

## WAV を結合する

通知などで文の一部だけが変わる場合は、複数の WAV を結合できます。ここでは入力した名前に合わせて挨拶を作ります。

```elixir
OpenJTalk.say("お名前を入力してください")
name_input = Kino.Input.text("名前")
```

名前を受け取ったら、名前の部分と挨拶の部分を別々に合成し、結合します。

```elixir
name =
  case Kino.Input.read(name_input) do
    "" -> "ぴよぴよ"
    n -> n
  end

{:ok, wav1} = OpenJTalk.to_wav_binary("#{name}さん")
{:ok, wav2} = OpenJTalk.to_wav_binary("元氣ですか？")

{:ok, merged_wav} = OpenJTalk.Wav.concat_binaries([wav1, wav2])
OpenJTalk.play_wav_binary(merged_wav)
```

この方法なら、固定の音声を保存しておき、変わる部分だけを合成できます。さらに詳しい使い方は [HexDocs](https://hexdocs.pm/open_jtalk_elixir) を参照してください。
