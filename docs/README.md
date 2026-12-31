# ドキュメント

このディレクトリには、利用ガイドと長期的な設計判断をまとめています。トップレベルの README はプロジェクトの入口、モジュール文書は公開 API のリファレンスです。

## はじめに

- [プロジェクト README](../README.md)：概要、導入、クイックスタート、主な API
- [`OpenJTalk` モジュール文書](https://hexdocs.pm/open_jtalk_elixir/OpenJTalk.html)：オプション、アセット解決、エラー、診断
- [ビルド](building.md)：ネイティブ依存関係、ビルド手順、開発時の確認
- [Nerves での利用](nerves.md)：ターゲットビルド、音声再生、ファームウェアサイズ
- [設計判断記録](adr/README.md)：長期的な設計判断とそのトレードオフ
- [リリースチェックリスト](../RELEASE.md)：メンテナー向けのパッケージ検証と公開手順

## 文書の優先順位

文書の記述が食い違う場合は、次の順に従います。

1. 現在の実装
2. モジュール文書とトップレベルの `README.md`
3. 承認済み ADR
4. Issue や PR に残る過去の議論

リリースチェックリストは作業手順を示すもので、アーキテクチャや公開 API の動作を定義しません。

## 構成

```text
docs/
|-- README.md
|-- building.md
|-- nerves.md
`-- adr/
    |-- README.md
    `-- NNNN-decision-title.md
```

## 開発と検証

- [開発の手順](../CONTRIBUTING.md)
- [CI の確認範囲](ci.md)
- [配布物の確認](license-compliance.md)
- [ホストと Nerves 実機での合成・再生検証](worklog/synthesis.md)
- [Nerves 実機での再生例](../examples/nerves/speak.exs)
