defmodule OpenJTalk.Player do
  @moduledoc false
  # Audio playback helpers for WAV produced by OpenJTalk.

  alias OpenJTalk.{Command, Options, Tempfile}

  @type playback_mode :: OpenJTalk.playback_mode()

  @type option :: OpenJTalk.player_option()

  # File-based player candidates (path + args).
  @file_players [
    {"aplay", ["-q"]},
    {"paplay", []},
    {"afplay", []},
    {"play", ["-q"]}
  ]

  @doc "Returns `true` if a supported file-based player is available."
  @spec available?() :: boolean()
  def available?(), do: match?({:ok, _}, resolve_player())

  @doc "Uniform info about the system audio player."
  @spec info() :: %{path: String.t() | nil, source: :system | :none}
  def info() do
    case resolve_player() do
      {:ok, {_cmd, _args, path}} -> %{path: path, source: :system}
      {:error, :no_player_found} -> %{path: nil, source: :none}
    end
  end

  @doc "Play a WAV from a file path."
  @spec play_wav_file(Path.t(), [option()]) :: :ok | {:error, term()}
  def play_wav_file(path, opts \\ []) do
    case resolve_player() do
      {:ok, {cmd, args, _abs}} ->
        case run_player(cmd, args ++ [path], opts) do
          {_out, 0} -> :ok
          {out, status} -> {:error, {:player_failed, status, String.trim(out)}}
        end

      {:error, _} = e ->
        e
    end
  end

  @spec play_wav_binary(iodata(), [option()]) :: :ok | {:error, term()}
  def play_wav_binary(wav_bytes, opts \\ []) do
    Tempfile.with_tmp_path("wav", fn path ->
      case File.write(path, wav_bytes) do
        :ok -> play_wav_file(path, opts)
        {:error, reason} -> {:error, {:write_failed, reason}}
      end
    end)
  end

  defp run_player(cmd, args, opts) do
    Command.run(cmd, args,
      stderr_to_stdout: true,
      timeout: Options.normalize_timeout(opts[:timeout])
    )
  end

  defp resolve_player() do
    Enum.find_value(@file_players, {:error, :no_player_found}, fn {cmd, args} ->
      case System.find_executable(cmd) do
        nil -> false
        path -> {:ok, {cmd, args, path}}
      end
    end)
  end
end
