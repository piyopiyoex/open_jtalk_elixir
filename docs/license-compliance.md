# 配布物の確認

## リポジトリ

[REUSE.toml](../REUSE.toml) とファイル内の SPDX 表記で区分を管理します。
プログラムとテストは Apache-2.0、文書とノートブックは CC-BY-4.0、簡単な設定とメタデータは CC0-1.0 です。
[NOTICE](../NOTICE) に転載した上流の著作権表示と条件はそのまま保持します。

新しいファイルを追加したら、対応する区分と [LICENSES](../LICENSES/) の原文を確認します。
CI と同じ REUSE 6.2.0 を使い、リポジトリのルートで `just check-license` または `reuse lint` を実行します。
この検査の対象は Git で管理するファイルです。アーカイブ内部の各素材は更新時に別途確認します。

## Hex パッケージ

`mix hex.build --unpack` で展開し、`LICENSE`、`LICENSES/`、`NOTICE`、`REUSE.toml` を確認します。
`vendor/` 以下の同梱物は GNU の `config.guess` と `config.sub` です。
どちらも [GPL-3.0-or-later と Autoconf の例外](https://spdx.org/licenses/Autoconf-exception-generic-3.0.html) が適用されます。
ソースやアセットのアーカイブは配布対象から外しています。

## ファームウェア

実際に収録するファイルに合わせて、以下の原文と NOTICE の表示を照合し、配布資料に含めます。

| 対象 | 配布元で確認するファイル |
| --- | --- |
| Open JTalk 1.11 と同梱 MeCab | `open_jtalk-1.11/COPYING`、`mecab/COPYING` |
| HTS Engine API 1.10 | `hts_engine_API-1.10/COPYING` |
| 標準辞書 | `open_jtalk_dic_utf_8-1.11/COPYING`（NAIST、UniDic Consortium、名古屋工業大学） |
| HTS Voice “Mei” 1.5 | MMDAgent Example 1.8 の `Voice/mei/COPYRIGHT.txt` と `README.txt` |

標準の音声は `mei_normal.htsvoice` のみです。クレジットは
「HTS Voice “Mei” © Nagoya Institute of Technology, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)」です。
同じ ZIP 内には [CC BY-NC 3.0](https://creativecommons.org/licenses/by-nc/3.0/) の素材もあるため、
ZIP 全体を配布する場合は各ディレクトリの表示を確認します。
独自の辞書や音声に差し替えた場合は、その配布元の条件と変更内容を確認してください。
