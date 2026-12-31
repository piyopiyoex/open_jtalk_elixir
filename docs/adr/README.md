# アーキテクチャ設計記録

このディレクトリには、`open_jtalk_elixir` で長期的に維持する設計判断を記録します。各文書の役割と優先順位は[ドキュメント一覧](../README.md)を参照してください。

使い方と現在の公開 API については、[プロジェクト README](../../README.md) とモジュール文書を参照してください。

| ADR | 判断 | 状態 |
| --- | --- | --- |
| [0001](0001-run-open-jtalk-as-an-external-cli.md) | Open JTalk を外部 CLI として実行する | 承認・実装済み |
| [0002](0002-build-native-dependencies-during-package-compilation.md) | パッケージのコンパイル時にネイティブ依存関係をビルドする | 承認・実装済み |
| [0003](0003-resolve-runtime-assets-by-priority.md) | 実行時アセットを優先順位に従って解決する | 承認・実装済み |
| [0004](0004-support-nerves-cross-compilation.md) | Nerves クロスコンパイルを標準ビルド経路として扱う | 承認・実装済み |

## 維持ルール

- 1 件の ADR に長期的な判断を 1 つ記録します。
- ファイル名は `NNNN-kebab-case-decision-title.md` にします。
- 提案、承認、却下、置き換えの状態を明記します。
- 後続の ADR が以前の判断を置き換える場合は、双方の記録から相互にリンクします。
- 実装と ADR が異なる場合は記録を更新するか、置き換える ADR を追加します。
- 運用手順や一時的な調査は ADR に含めません。
- 公開 API の詳細はモジュール文書またはトップレベルの `README.md` に記載します。

## 形式

```text
# ADR NNNN: 判断のタイトル

## 状態
## 背景
## 判断
## 影響
### 利点
### コスト
## 制約
## 参考資料
```
