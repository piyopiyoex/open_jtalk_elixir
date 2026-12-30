@default:
    just --list

# 開発環境の依存関係を取得する
setup:
    mix deps.get

# 音声デバイスを使わずにホストで検証する
test:
    mix test

lint:
    mix format --check-formatted
    shellcheck -x scripts/*.sh test/scripts/*.sh
    bash test/scripts/vendor_download_test.sh
    MIX_ENV=lint mix compile --warnings-as-errors
    mix credo --all --strict --format=oneline
    mix dialyzer --format short

check: lint test

# REUSE 6.2.0 でファイルごとの著作権表示とライセンスを確認する
check-license:
    @reuse lint
