defmodule OpenJTalk.TempfileTest do
  use ExUnit.Case, async: true

  test "with_tmp_path/2 cleans up the path afterwards" do
    returned_path =
      OpenJTalk.Tempfile.with_tmp_path("txt", fn path ->
        File.write!(path, "hello")
        assert File.exists?(path)
        path
      end)

    # The function returns whatever the callback returns, but the file is removed.
    assert is_binary(returned_path)
    refute File.exists?(returned_path)
  end

  test "例外が発生しても予約したファイルを削除する" do
    assert_raise RuntimeError, fn ->
      OpenJTalk.Tempfile.with_tmp_path("txt", fn path ->
        assert {:error, :eexist} = File.write(path, "", [:exclusive])
        send(self(), {:path, path})
        raise "失敗"
      end)
    end

    assert_received {:path, path}
    refute File.exists?(path)
  end
end
