defmodule OpenJTalk.Synth do
  @moduledoc false
  # Build and run the `open_jtalk` CLI for synthesis.

  alias OpenJTalk.{Assets, Command, Options, Tempfile}

  @typedoc "Use the canonical top-level synth option type."
  @type option :: OpenJTalk.synth_option()

  @base_alpha 0.55

  def write(text, out, opts) do
    with :ok <- validate_text(text),
         {:ok, argv} <- args(out, opts) do
      Tempfile.with_tmp_path("txt", &synthesize(&1, text, argv, opts[:timeout], out))
    end
  end

  defp synthesize(txt, text, argv, timeout, out) do
    with :ok <- File.write(txt, [text, "\n"]),
         {:ok, _} <- run(argv ++ [txt], timeout) do
      validate_output(out)
    end
  end

  # Open JTalk 1.11 は fgets(buf, 1023, fp) で一度だけ読み込む。
  defp validate_text(text) do
    cond do
      byte_size(text) > 1022 or normalized_size(text) > 1023 ->
        {:error, :text_too_long}

      not String.valid?(text) or String.contains?(text, ["\n", "\r", <<0>>]) or
          String.trim(text) == "" ->
        {:error, :invalid_text}

      true ->
        :ok
    end
  end

  # text2mecab は ASCII の印字可能文字を全角に変換し、末尾に NUL を付加する。
  defp normalized_size(text) do
    for <<byte <- text>>, byte in 32..126, reduce: byte_size(text) do
      size -> size + 2
    end
  end

  # HTS Engine の出力は固定長ヘッダーのモノラル 16 bit PCM。
  defp validate_output(path) do
    with {:ok, %{size: size}} <- File.stat(path),
         {:ok, result} <-
           File.open(path, [:read, :binary], &check_header(&1, size)) do
      result
    end
  end

  defp check_header(io, size) do
    case IO.binread(io, 44) do
      <<"RIFF", riff::little-32, "WAVEfmt ", 16::little-32, 1::little-16, 1::little-16,
        rate::little-32, bytes::little-32, 2::little-16, 16::little-16, "data", data::little-32>>
      when riff + 8 == size and data + 44 == size and data > 0 and rem(data, 2) == 0 and
             rate > 0 and bytes == rate * 2 ->
        :ok

      {:error, _} = error ->
        error

      _ ->
        {:error, :invalid_wav}
    end
  end

  @doc """
  Build the `open_jtalk` argv to synthesize into `wav_out`.

  Returns `{:ok, [bin | args]}` ready for `run/2`.
  """
  @spec args(Path.t(), [option()]) :: {:ok, [binary]} | {:error, term}
  def args(wav_out, user_opts) do
    with {:ok, bin} <- Assets.resolve_bin(),
         {:ok, dic} <- Assets.resolve_dictionary(user_opts[:dictionary]),
         {:ok, voice} <- Assets.resolve_voice(user_opts[:voice]) do
      alpha = Options.clamp(@base_alpha + (user_opts[:timbre] || 0.0), 0.0, 1.0)
      rate = Options.clamp(user_opts[:rate] || 1.0, 0.5, 2.0)
      fm = Options.clamp(user_opts[:pitch_shift] || 0, -24, 24)
      gain = Options.clamp(user_opts[:gain] || 0, -20, 20)

      args =
        [
          "-x",
          dic,
          "-m",
          voice,
          "-ow",
          wav_out,
          "-a",
          to_string(alpha),
          "-r",
          to_string(rate),
          "-g",
          to_string(gain)
        ]
        |> maybe_add_fm(fm)

      {:ok, [bin | args]}
    end
  end

  @doc """
  Run the `open_jtalk` command via the configured command runner.

  Returns `{:ok, stdout}` or `{:error, {:open_jtalk_exit, status, trimmed_output}}`.
  """
  @spec run([binary], pos_integer() | nil) :: {:ok, binary} | {:error, term}
  def run([bin | args], timeout_ms) do
    env = [{"LC_ALL", "C"}] ++ ld_path_env()
    timeout = Options.normalize_timeout(timeout_ms)

    case Command.run(bin, args, env: env, stderr_to_stdout: true, timeout: timeout) do
      {out, 0} -> {:ok, out}
      {out, status} -> {:error, {:open_jtalk_exit, status, String.trim(out)}}
    end
  end

  defp maybe_add_fm(args, 0), do: args
  defp maybe_add_fm(args, fm), do: args ++ ["-fm", to_string(fm)]

  # RPATH from the Makefile should already point to priv/lib.
  # LD_LIBRARY_PATH is a fallback if users partially static-link.
  defp ld_path_env() do
    libdir = Application.app_dir(:open_jtalk_elixir, "priv/lib")

    if File.dir?(libdir) do
      [
        {"LD_LIBRARY_PATH", libdir <> ":" <> (System.get_env("LD_LIBRARY_PATH") || "")},
        # macOS uses DYLD_LIBRARY_PATH; harmless elsewhere
        {"DYLD_LIBRARY_PATH", libdir <> ":" <> (System.get_env("DYLD_LIBRARY_PATH") || "")}
      ]
    else
      []
    end
  end
end
