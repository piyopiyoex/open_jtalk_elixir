# 依存関係を組み込んだ Nerves 実機の IEx で実行します。
IO.inspect(OpenJTalk.info(), label: "実行環境")

case OpenJTalk.say("音声出力のテストです。") do
  :ok -> IO.puts("再生コマンドが正常終了しました。音声が聞こえたか確認してください。")
  {:error, reason} -> IO.inspect(reason, label: "合成または再生に失敗しました")
end
