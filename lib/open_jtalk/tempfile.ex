defmodule OpenJTalk.Tempfile do
  @moduledoc false

  def with_tmp_path(ext, fun), do: with_tmp_path(ext, System.tmp_dir(), fun)
  def with_tmp_path(_, nil, _), do: {:error, :no_tmp_dir}

  def with_tmp_path(ext, dir, fun) do
    name = Base.url_encode64(:crypto.strong_rand_bytes(16), padding: false)
    path = Path.join(dir, "ojt-#{name}.#{ext}")

    with :ok <- File.write(path, "", [:exclusive]) do
      try do
        with :ok <- File.chmod(path, 0o600), do: fun.(path)
      after
        File.rm(path)
      end
    end
  end
end
