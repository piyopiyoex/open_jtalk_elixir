# ホストでの音声合成の検証

Linux x86_64、Elixir 1.19.5、OTP 28 で確認しました。

変更前の abd57e5 では「こんにちは」と「こんにちは」に改行と「さようなら」を続けた入力で、同じ 111,884 バイトの WAV が生成されました。
また、出力先に `/dev/null/nonexistent.wav` を指定しても成功を返しました。

変更後は外部 MeCab をビルドせず、空のビルドディレクトリから合成テストを実行しました。
複数行入力と存在しない出力ディレクトリの回帰テストは [OpenJTalkTest](../../test/open_jtalk_test.exs) にあります。
音声出力と Nerves 実機での動作は未確認です。

## SHARP Brain PW-SH6 向けの検証

2026-12-31（日本時間）に Linux x86_64 で `OPENJTALK_AUDIO_TESTS=1 just check` を実行し、再生を含む 46 件が成功しました。音の聞き取りは未確認です。

SHARP Brain 用の ARM ツールチェーンでビルドすると、従来は CLI の生成後にホスト上で ARM 用の `mecab-dict-index` を実行し、`Exec format error` が出てもビルドが成功扱いになりました。
辞書を生成するサブディレクトリを対象から外した後は、このエラーがなく、静的リンクした ARM EABI5 の CLI が生成されました。

実機ではファームウェアを書き換えず、`ebin` と `priv` を一時配置しました。
CLI、`sys.dic`、Mei の SHA-256 がホストと一致し、`OpenJTalk.info/0` で各パスと `/usr/bin/aplay` を確認しました。
「こんにちは」の合成と再生を続けて呼ぶテストの結果が返る前に USB 接続が切れました。切断原因、実機での合成結果、再生結果は未確認です。
