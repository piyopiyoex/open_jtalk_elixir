defmodule OpenJTalk.Wav do
  @moduledoc """
  Minimal WAV utilities: parse and concatenate WAVs that share the same format.

  Supported formats:
    * PCM (audio_format = 1)
    * IEEE float (audio_format = 3)

  Notes:
    * All inputs must have identical: `audio_format`, `channels`, `sample_rate`,
      `bits_per_sample`, `block_align`, `byte_rate`, and any format-extra bytes.
    * This module ignores non-essential chunks (e.g., `LIST`, `cue `). The output
      contains a canonical `fmt ` (format) and `data` only, sized correctly for the
      combined audio.
  """

  @typedoc "Parsed `fmt ` (format) information."
  @type format :: %{
          audio_format: 1 | 3,
          channels: pos_integer,
          sample_rate: pos_integer,
          byte_rate: pos_integer,
          block_align: pos_integer,
          bits_per_sample: pos_integer,
          extra: binary
        }

  @doc """
  Concatenate multiple WAV binaries into a single valid WAV.

  All inputs must have the same format parameters (PCM/float, channels, rate, etc.).

  Returns `{:ok, binary}` or `{:error, reason}`.
  """
  @spec concat_binaries([binary]) :: {:ok, binary} | {:error, term}
  def concat_binaries(list) when is_list(list) do
    with {:ok, parsed} <- parse_all(list),
         :ok <- ensure_same_format(parsed),
         {format, iodata} <- stitch(parsed) do
      {:ok, build_wav(format, iodata)}
    end
  end

  @doc """
  Read and concatenate multiple WAV files indicated by paths.

  Returns `{:ok, binary}` or `{:error, {:file_read_failed, path, reason}}`.
  """
  @spec concat_files([Path.t()]) :: {:ok, binary} | {:error, term}
  def concat_files(paths) when is_list(paths) do
    with {:ok, bins} <- read_all(paths) do
      concat_binaries(bins)
    end
  end

  @doc false
  @spec parse(binary) :: {:ok, %{format: format, data: binary}} | {:error, term}
  def parse(<<"RIFF", riff_size::little-32, "WAVE", rest::binary>>) do
    if riff_size == byte_size(rest) + 4 do
      case scan_chunks(rest, %{}, nil) do
        {:ok, format, data} -> {:ok, %{format: format, data: data}}
        {:error, _} = e -> e
      end
    else
      {:error, :invalid_riff_size}
    end
  end

  def parse(_), do: {:error, :not_a_wav}

  defp read_all(paths) do
    paths
    |> Enum.reduce_while({:ok, []}, fn p, {:ok, acc} ->
      case File.read(p) do
        {:ok, bin} -> {:cont, {:ok, [bin | acc]}}
        {:error, reason} -> {:halt, {:error, {:file_read_failed, p, reason}}}
      end
    end)
    |> case do
      {:ok, bins} -> {:ok, Enum.reverse(bins)}
      error -> error
    end
  end

  defp parse_all(bins) do
    bins
    |> Enum.with_index()
    |> Enum.reduce_while({:ok, []}, fn {bin, idx}, {:ok, acc} ->
      case parse(bin) do
        {:ok, parsed} -> {:cont, {:ok, [parsed | acc]}}
        {:error, reason} -> {:halt, {:error, {:parse_failed, idx, reason}}}
      end
    end)
    |> case do
      {:ok, rev} -> {:ok, Enum.reverse(rev)}
      other -> other
    end
  end

  # Chunk scanner: find "fmt " and "data" (ignores others).
  defp scan_chunks(<<"fmt ", size::little-32, body::binary-size(size), rest::binary>>, acc, data) do
    with {:ok, format} <- parse_format(body),
         {:ok, rest} <- skip_padding(rest, size) do
      scan_chunks(rest, Map.put(acc, :format, format), data)
    end
  end

  defp scan_chunks(<<"data", size::little-32, body::binary-size(size), rest::binary>>, acc, nil) do
    with {:ok, rest} <- skip_padding(rest, size) do
      scan_chunks(rest, acc, body)
    end
  end

  # skip any other chunk
  defp scan_chunks(
         <<_id::binary-4, size::little-32, _skip::binary-size(size), rest::binary>>,
         acc,
         data
       ) do
    with {:ok, rest} <- skip_padding(rest, size) do
      scan_chunks(rest, acc, data)
    end
  end

  defp scan_chunks(<<>>, %{format: format}, data) when is_map(format) and is_binary(data),
    do: {:ok, format, data}

  defp scan_chunks(<<>>, _acc, _data), do: {:error, :missing_format_or_data}
  defp scan_chunks(_malformed, _acc, _data), do: {:error, :malformed_chunk}

  defp skip_padding(<<_padding, rest::binary>>, size) when rem(size, 2) == 1,
    do: {:ok, rest}

  defp skip_padding(<<>>, size) when rem(size, 2) == 1,
    do: {:error, :missing_chunk_padding}

  defp skip_padding(rest, _size), do: {:ok, rest}

  defp parse_format(<<
         audio_format::little-16,
         channels::little-16,
         sample_rate::little-32,
         byte_rate::little-32,
         block_align::little-16,
         bits_per_sample::little-16,
         rest::binary
       >>)
       when audio_format in [1, 3] do
    with {:ok, extra} <- parse_format_extra(rest) do
      {:ok,
       %{
         audio_format: audio_format,
         channels: channels,
         sample_rate: sample_rate,
         byte_rate: byte_rate,
         block_align: block_align,
         bits_per_sample: bits_per_sample,
         extra: extra
       }}
    end
  end

  defp parse_format(_), do: {:error, :unsupported_or_malformed_format}

  defp parse_format_extra(<<>>), do: {:ok, <<>>}
  defp parse_format_extra(<<0::little-16>>), do: {:ok, <<>>}

  defp parse_format_extra(<<size::little-16, extra::binary-size(size)>>),
    do: {:ok, extra}

  defp parse_format_extra(_), do: {:error, :unsupported_or_malformed_format}

  # Verify each parsed header’s internal consistency & all formats match.
  defp ensure_same_format([]), do: {:error, :empty_input}

  defp ensure_same_format([first | _] = parsed) do
    Enum.reduce_while(parsed, :ok, fn %{format: format, data: data}, :ok ->
      cond do
        not consistent?(format) or rem(byte_size(data), format.block_align) != 0 ->
          {:halt, {:error, :inconsistent_format}}

        format != first.format ->
          {:halt, {:error, :mismatched_formats}}

        true ->
          {:cont, :ok}
      end
    end)
  end

  # byte_rate must equal sample_rate * channels * (bits_per_sample / 8)
  # block_align must equal channels * (bits_per_sample / 8)
  defp consistent?(%{
         audio_format: encoding,
         channels: channels,
         sample_rate: sample_rate,
         byte_rate: byte_rate,
         block_align: block_align,
         bits_per_sample: bits_per_sample
       }) do
    bytes_per_sample = div(bits_per_sample, 8)

    channels > 0 and sample_rate > 0 and bits_per_sample in [8, 16, 24, 32] and
      (encoding == 1 or bits_per_sample == 32) and
      block_align == channels * bytes_per_sample and byte_rate == sample_rate * block_align
  end

  defp stitch(parsed_list) do
    format = hd(parsed_list).format
    data_iodata = Enum.map(parsed_list, & &1.data)
    {format, data_iodata}
  end

  defp build_wav(format, data_iodata) do
    data_size = IO.iodata_length(data_iodata)
    format_chunk = encode_format(format)
    format_size = byte_size(format_chunk)
    riff_size = 4 + padded_chunk_size(format_size) + padded_chunk_size(data_size)

    iodata = [
      "RIFF",
      <<riff_size::little-32>>,
      "WAVE",
      "fmt ",
      <<format_size::little-32>>,
      format_chunk,
      chunk_padding(format_size),
      "data",
      <<data_size::little-32>>,
      data_iodata,
      chunk_padding(data_size)
    ]

    IO.iodata_to_binary(iodata)
  end

  defp padded_chunk_size(size), do: 8 + size + padding_size(size)

  defp encode_format(%{
         audio_format: audio_format,
         channels: channels,
         sample_rate: sample_rate,
         byte_rate: byte_rate,
         block_align: block_align,
         bits_per_sample: bits_per_sample,
         extra: extra
       }) do
    base = <<
      audio_format::little-16,
      channels::little-16,
      sample_rate::little-32,
      byte_rate::little-32,
      block_align::little-16,
      bits_per_sample::little-16
    >>

    case extra do
      <<>> ->
        base

      _ ->
        <<base::binary, byte_size(extra)::little-16, extra::binary>>
    end
  end

  defp chunk_padding(size) when rem(size, 2) == 1, do: <<0>>
  defp chunk_padding(_size), do: <<>>

  defp padding_size(size) when rem(size, 2) == 1, do: 1
  defp padding_size(_size), do: 0
end
