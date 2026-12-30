defmodule OpenJTalkTest do
  use ExUnit.Case, async: true

  @tag :tmp_dir
  test "to_wav_file/2 writes a WAV to the given path", %{tmp_dir: tmp_dir} do
    out = Path.join(tmp_dir, "ojt_#{System.unique_integer([:positive])}.wav")
    assert {:ok, ^out} = OpenJTalk.to_wav_file("テストです。", out: out)
    assert File.exists?(out)
    assert {:ok, <<"RIFF", _::binary>>} = File.read(out)
    assert File.stat!(out).size > 44
  end

  @tag :tmp_dir
  test "to_wav_file/2 overwrites an existing file at :out", %{tmp_dir: tmp_dir} do
    out = Path.join(tmp_dir, "already_there.wav")
    :ok = File.write(out, "<<not-a-wave>>")
    assert {:ok, ^out} = OpenJTalk.to_wav_file("上書きのテストです。", out: out)
    assert {:ok, <<"RIFF", _::binary>>} = File.read(out)
  end

  test "to_wav_binary/2 returns RIFF WAV bytes" do
    assert {:ok, <<"RIFF", _::binary>>} = OpenJTalk.to_wav_binary("こんにちは")
  end

  test "public functions reject options that do not apply" do
    assert_raise ArgumentError, ~r/invalid option\(s\) for synth/, fn ->
      OpenJTalk.to_wav_binary("こんにちは", out: "/tmp/ignored.wav")
    end

    assert_raise ArgumentError, ~r/invalid option\(s\) for player/, fn ->
      OpenJTalk.play_wav_binary(<<>>, voice: "/tmp/ignored.htsvoice")
    end

    assert_raise ArgumentError, ~r/invalid option\(s\) for say/, fn ->
      OpenJTalk.say("こんにちは", out: "/tmp/ignored.wav")
    end
  end

  test "合成できない入力を明示的に拒否する" do
    for text <- ["", "  ", "あ\nい", "あ\rい", <<0>>, <<255>>] do
      assert {:error, :invalid_text} = OpenJTalk.to_wav_binary(text)
    end

    assert {:error, :text_too_long} = OpenJTalk.say(String.duplicate("A", 342))
    assert {:error, :text_too_long} = OpenJTalk.say(String.duplicate("あ", 341))
  end

  @tag :tmp_dir
  test "出力先のディレクトリがなければ失敗する", %{tmp_dir: dir} do
    assert {:error, :enoent} = OpenJTalk.to_wav_file("声", out: Path.join(dir, "missing/out.wav"))
  end

  test "出力先を省略すると呼び出し元にファイルが残る" do
    assert {:ok, path} = OpenJTalk.to_wav_file("声")
    on_exit(fn -> File.rm(path) end)
    assert File.read!(path) |> OpenJTalk.Wav.parse() |> elem(0) == :ok
  end

  @tag :tmp_dir
  test "出力先のシンボリックリンクを置き換えない", %{tmp_dir: dir} do
    out = Path.join(dir, "link.wav")
    File.ln_s!("missing.wav", out)
    assert {:error, :invalid_destination} = OpenJTalk.to_wav_file("声", out: out)
    assert File.read_link!(out) == "missing.wav"
  end
end
