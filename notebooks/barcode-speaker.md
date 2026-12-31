# OpenJTalk でバーコードを読み上げる

```elixir
Mix.install([
  {:open_jtalk_elixir, "~> 0.4"}
])
```

## 概要

0〜9 の読み上げをそれぞれ WAV にしてメモリに保存し、バーコードの数字の並びに合わせて結合・再生します。

## 再生を確認する

```elixir
OpenJTalk.say("元氣ですか、元氣があればなんでもできる")
```

音声が聞こえれば、次に進めます。

## 数字ごとの WAV を再利用する

`"4901234567890"` のような数字列では、各桁の読み上げを繰り返し使えます。各数字を一度だけ合成し、短い WAV としてキャッシュします。

```elixir
digit_wav_lookup =
  0..9
  |> Enum.map(&Integer.to_string/1)
  |> Map.new(fn digit ->
    {:ok, wav} = OpenJTalk.to_wav_binary(digit)
    {digit, wav}
  end)
```

数字ごとに WAV を取り出し、入力順に結合して再生します。

```elixir
barcode = "4901234567890"

{:ok, merged} =
  barcode
  |> String.graphemes()
  |> Enum.map(&Map.fetch!(digit_wav_lookup, &1))
  |> then(&OpenJTalk.Wav.concat_binaries(&1))

OpenJTalk.play_wav_binary(merged)
```

キャッシュを準備しておくと、読み上げるたびに合成処理を実行せずに済みます。特に Nerves などのリソースが限られた機器で処理量を抑えられます。

## DigitSpeaker にまとめる

次のモジュールは 0〜9 の音声を並行で合成し、WAV を `:persistent_term` にキャッシュします。読み上げ時は入力から数字のみを取り出し、対応する WAV を結合します。

```elixir
defmodule SampleApp.DigitSpeaker do
  @digits Enum.map(0..9, &Integer.to_string/1)
  @cache_key {__MODULE__, :digit_wav_cache}

  @spec speak_barcode(String.t(), keyword) :: :ok | {:error, term}
  def speak_barcode(barcode, opts \\ []) when is_binary(barcode) do
    cache = get_or_build_cache()

    wavs =
      barcode
      |> String.graphemes()
      |> Enum.filter(&(&1 in @digits))
      |> Enum.map(&Map.fetch!(cache, &1))

    case wavs do
      [] ->
        {:error, :blank}

      _ ->
        with {:ok, merged} <- OpenJTalk.Wav.concat_binaries(wavs) do
          OpenJTalk.play_wav_binary(merged, opts)
        end
    end
  end

  defp get_or_build_cache do
    case :persistent_term.get(@cache_key, :none) do
      :none ->
        cache = build_cache()
        :persistent_term.put(@cache_key, cache)
        cache

      cache ->
        cache
    end
  end

  defp build_cache do
    @digits
    |> Task.async_stream(&synthesize_digit/1, timeout: :infinity, ordered: true)
    |> Enum.map(fn
      {:ok, {:ok, {digit, wav}}} -> {digit, wav}
      {:ok, {:error, {digit, reason}}} -> raise "digit #{digit} synthesis failed: #{inspect(reason)}"
      {:exit, reason} -> raise "task exit during synthesis: #{inspect(reason)}"
      other -> raise "unexpected task result: #{inspect(other)}"
    end)
    |> Map.new()
  end

  defp synthesize_digit(digit) do
    case OpenJTalk.to_wav_binary(digit) do
      {:ok, wav} -> {:ok, {digit, wav}}
      {:error, reason} -> {:error, {digit, reason}}
    end
  end
end
```

サンプルのバーコードを読み上げます。

```elixir
SampleApp.DigitSpeaker.speak_barcode("4901234567890")
```

必要な辞書と音声モデルがそろっていればオフラインで利用できます。初回の合成後はキャッシュした WAV を結合して再生します。
