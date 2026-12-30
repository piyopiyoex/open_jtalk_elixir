# CI の確認範囲

[ワークフロー](../.github/workflows/ci.yml)は PR と main への push で実行します。

| ジョブ | 確認する内容 |
| --- | --- |
| license | REUSE でファイルごとの著作権表示、ライセンス識別子、原文の有無を検査 |
| lint | Elixir の書式、コンパイル警告、Credo、Dialyzer、ShellCheck、取得元の切り替えとハッシュ検証 |
| test | Linux と macOS で辞書と音声モデルを組み込み、実際に WAV を合成して検証 |
| クロスコンパイル | aarch64 向けにビルドし、実行ファイルのアーキテクチャを確認 |
| Hex パッケージ | アーカイブの内容を確認し、展開先で外部ソースを取得してコンパイル |

CI では音声出力と Nerves 実機での動作を確認しません。
ホストの再生テストは `OPENJTALK_AUDIO_TESTS=1 mix test` で有効になります。
プレーヤーが見つからない場合は再生をスキップします。
実機では [Nerves の手順](nerves.md) に従い、ターゲット名、音声出力先、実行結果を記録してください。
