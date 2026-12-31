defmodule OpenJTalk do
  @external_resource "README.md"
  @moduledoc File.read!("README.md")
             |> String.split("<!-- MODULEDOC -->")
             |> Enum.fetch!(1)
             |> Kernel.<>("""
             合成した音声をそのまま再生するには `say/2` を使います。
             WAV データを取得するには `to_wav_binary/2`、ファイルに保存するには
             `to_wav_file/2` を使います。

                 {:ok, wav} = OpenJTalk.to_wav_binary("こんにちは", rate: 1.1)
                 {:ok, path} = OpenJTalk.to_wav_file("こんにちは", out: "/tmp/greeting.wav")

             ## オプション

             合成には `t:synth_option/0` を指定できます。`say/2` では再生用の
             `t:player_option/0`、`to_wav_file/2` では出力先の `:out` も指定できます。
             無効なオプションは処理前に `ArgumentError` となります。
             合成パラメーターの数値が範囲外の場合は最も近い境界値を使います。

             ## 実行時アセット

             `open_jtalk` 実行ファイル、`sys.dic` を含む辞書ディレクトリ、
             HTS 音声モデルをそれぞれ次の順に探します。

             1. 環境変数 `OPENJTALK_CLI`、`OPENJTALK_DICTIONARY_DIR`、`OPENJTALK_VOICE`
             2. アプリケーションの `priv/` に同梱したファイル
             3. システムにインストールされたファイル

             呼び出し時に指定した `:dictionary` と `:voice` は自動検索より優先されます。
             自動検索に成功すると結果をキャッシュします。実行中に環境変数やファイルの
             配置を変更した場合は、次の合成前にキャッシュを消去してください。

                 OpenJTalk.Assets.reset_cache()

             各ファイルのパスと検索元は `info/0` で確認できます。

             ## エラーと診断

             実行時に失敗すると `{:error, reason}` を返します。主な原因は次のとおりです。

               * `{:binary_missing, paths}`、`{:dictionary_missing, path}`、
                 `{:voice_missing, path}` は必要なファイルが見つからないことを示します。
               * `{:open_jtalk_exit, status, output}` は合成の失敗を示します。
               * `:invalid_text` は不正な UTF-8、空白のみ、改行、NUL を含む入力、
                 `:text_too_long` は 1022 バイトまたは ASCII 全角換算で 1023 バイトを超える入力を示します。
               * `:invalid_wav` は出力の欠損または破損、`:no_tmp_dir` は一時ディレクトリの
                 不在を示します。ファイル操作の失敗時は OS のエラー理由を返します。
               * `:no_player_found` は再生コマンドが見つからない場合、
                 `{:player_failed, status, output}` は再生に失敗した場合に返します。

             制限時間を超えると `status` は `:timeout` になります。音が出ない場合は
             `to_wav_binary/2` で合成の成否を、`info/0` で再生コマンドを確認できます。
             """)

  @typedoc "声質の補正量。基準値 0.55 に加算し、結果を 0.0〜1.0 に収めます。実効範囲は -0.55〜0.45 です。"
  @type timbre :: float()

  @typedoc "音の高さの補正量（半音単位、-24〜24）。"
  @type pitch_shift :: -24..24

  @typedoc "話速の倍率（0.5〜2.0）。"
  @type rate :: float()

  @typedoc "出力ゲイン（-20〜20 dB）。"
  @type gain :: number()

  @typedoc """
  再生モード。

    * `:auto` と `:file` はファイル経由で再生します。
    * `:stdin` は互換性のため受け付け、同じくファイルを使用します。
  """
  @type playback_mode :: :auto | :file | :stdin

  @typedoc """
  再生オプション。

    * `:playback_mode` は `t:playback_mode/0` のいずれか（既定値は `:auto`）
    * `:timeout` は制限時間を表す正の整数（ミリ秒単位、既定値は `20_000`）
  """
  @type player_option ::
          {:timeout, pos_integer()}
          | {:playback_mode, playback_mode()}

  @typedoc """
  合成オプション。

    * `:timbre` は声質の補正量（`t:timbre/0`、既定値は `0.0`）
    * `:pitch_shift` は音の高さの補正量（`t:pitch_shift/0`、既定値は `0`）
    * `:rate` は話速の倍率（`t:rate/0`、既定値は `1.0`）
    * `:gain` は出力ゲイン（`t:gain/0`、既定値は `0`）
    * `:voice` は `.htsvoice` ファイルのパス
    * `:dictionary` は `sys.dic` を含むディレクトリのパス
    * `:timeout` は制限時間を表す正の整数（ミリ秒単位、既定値は `20_000`）
  """
  @type synth_option ::
          {:timbre, timbre()}
          | {:pitch_shift, pitch_shift()}
          | {:rate, rate()}
          | {:gain, gain()}
          | {:voice, Path.t()}
          | {:dictionary, Path.t()}
          | {:timeout, pos_integer()}

  @typedoc "合成オプションまたは WAV の出力先を指定する `:out`。"
  @type wav_file_option :: synth_option() | {:out, Path.t()}

  @typedoc "`say/2` で使える合成・再生オプション。"
  @type say_option :: player_option() | synth_option()

  alias OpenJTalk.{Options, Player, Synth, Tempfile}

  @typedoc "各構成要素のパスと検索元。"
  @type info_entry :: %{path: String.t() | nil, source: :env | :bundled | :system | :none}

  @typedoc "`info/0` が返す環境情報。"
  @type info_map :: %{
          bin: info_entry(),
          dictionary: info_entry(),
          voice: info_entry(),
          audio_player: info_entry()
        }

  @doc """
  合成・再生オプションと出力先 `:out` を検証し、元の `opts` を返します。

  未知のキー、無効な再生モード、正の整数以外の `:timeout` などを指定すると
  `ArgumentError` が発生します。
  """
  @spec validate_options!(keyword) :: keyword
  def validate_options!(opts), do: Options.validate!(opts)

  @doc """
  `text` を音声に合成して WAV ファイルに保存します。

  `:out` を省略すると、システムの一時ディレクトリに一意のパスを生成します。

  出力先と同じディレクトリで合成し、検証後にファイルを置き換えます。
  ディレクトリへの書き込み権限が必要です。既存ファイルの権限は引き継ぎません。
  シンボリックリンクなど通常ファイル以外には `{:error, :invalid_destination}` を返します。

  ## 使用例

      {:ok, path} = OpenJTalk.to_wav_file("こんにちは", out: "/tmp/greeting.wav")
  """
  @spec to_wav_file(binary, [wav_file_option()]) :: {:ok, Path.t()} | {:error, term()}
  def to_wav_file(text, opts \\ []) when is_binary(text) do
    opts = Options.validate_for!(opts, :wav_file)
    out = opts[:out]
    dir = if out, do: Path.dirname(out), else: System.tmp_dir()

    Tempfile.with_tmp_path("wav", dir, fn tmp ->
      destination = out || String.replace_suffix(tmp, ".wav", "-output.wav")

      with :ok <- check_destination(destination),
           :ok <- Synth.write(text, tmp, opts),
           :ok <- File.rename(tmp, destination) do
        {:ok, destination}
      end
    end)
  end

  defp check_destination(path) do
    case File.lstat(path) do
      {:error, :enoent} -> :ok
      {:ok, %{type: :regular}} -> :ok
      {:ok, _} -> {:error, :invalid_destination}
      {:error, _} = error -> error
    end
  end

  @doc """
  `text` を音声に合成し、RIFF/WAV 形式のバイナリを返します。

  ## 使用例

      {:ok, wav} = OpenJTalk.to_wav_binary("こんにちは", rate: 1.1)
  """
  @spec to_wav_binary(binary, [synth_option()]) :: {:ok, binary} | {:error, term()}
  def to_wav_binary(text, opts \\ []) when is_binary(text) do
    opts = Options.validate_for!(opts, :synth)

    Tempfile.with_tmp_path("wav", fn tmp ->
      with :ok <- Synth.write(text, tmp, opts), do: File.read(tmp)
    end)
  end

  @doc """
  メモリ上の RIFF/WAV データを再生します。

  再生中のみ一時ファイルを使用します。
  """
  @spec play_wav_binary(iodata(), [player_option()]) :: :ok | {:error, term()}
  def play_wav_binary(wav_bytes, opts \\ []) do
    _ = Options.validate_for!(opts, :player)
    Player.play_wav_binary(wav_bytes, opts)
  end

  @doc "指定した WAV ファイルを再生します。オプションは `t:player_option/0` を参照してください。"
  @spec play_wav_file(Path.t(), [player_option()]) :: :ok | {:error, term()}
  def play_wav_file(path, opts \\ []) do
    _ = Options.validate_for!(opts, :player)
    Player.play_wav_file(path, opts)
  end

  @doc """
  Open JTalk で `text` を音声に合成して再生します。

  合成した一時 WAV ファイルを再生し、終了時に削除します。

  ## 使用例

      :ok = OpenJTalk.say("こんにちは", pitch_shift: 2)
  """
  @spec say(binary, [say_option()]) :: :ok | {:error, term()}
  def say(text, opts \\ []) do
    opts = Options.validate_for!(opts, :say)

    Tempfile.with_tmp_path("wav", fn tmp ->
      with :ok <- Synth.write(text, tmp, opts), do: Player.play_wav_file(tmp, opts)
    end)
  end

  @doc """
  実行ファイル、辞書、音声モデル、再生コマンドのパスと検索元を返します。

  検索元は環境変数（`:env`）、同梱ファイル（`:bundled`）、システム（`:system`）の
  いずれかです。見つからなかった場合は `:none` です。
  """
  @spec info() :: {:ok, info_map()}
  def info() do
    OpenJTalk.Info.info()
  end
end
