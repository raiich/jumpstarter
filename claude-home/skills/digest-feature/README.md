# Digest Feature

実装を使う・変更する・レビューする人が知りたいことを、実装（コード・定義ファイル）から読み取り、図と具体例の md にまとめるスキル。

## 実行例

```
❯ /digest-feature 注文のキャンセルで在庫と返金がどう動くか知りたい

● digest-feature を実行します。知りたいことと、書き出すファイルの割り当てです。

  - 知りたいこと: キャンセルで在庫が戻る順序、返金が発行される条件
  - README.md: 構成図・クラス図・注文の状態遷移図
  - cancel-scenarios.md: 支払い前のキャンセル / 支払い後のキャンセル

  ## 書いたファイル（.local/features/order-cancel/）

  - README.md
  - cancel-scenarios.md

  ## 食い違い

  - openapi.yaml の cancelOrder は 204、実装は 200 と本文を返す（図の Note に記載）

  ## 落としたもの

  - 定期注文のキャンセル（知りたいことから遠い）
```
