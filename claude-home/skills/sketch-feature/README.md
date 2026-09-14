# Sketch Feature

機能の追加・改修の要求を、独立した設計書ではなく実コードのスタブとコメントで起こし、人間のレビューゲートまで運ぶスキル。スタブ作成はサブエージェントへ委譲し、進行役は判断とゲートだけを保持します。

## 実行例

```
❯ /sketch-feature 一覧画面が遅いので速くしたい

● sketch-feature を実行します。ヒアリング → スケッチ → レビュー の順に進めます。

  [調査] ideas/list-performance.md を入力に取り込み、一覧取得の経路と既存の検証基盤を確認
  [ヒアリング] 4 問
        「速く」の定義: P95 < 500ms / 体感で待たない / 現状比 50% 短縮
        正しさの担保:  ゴールデン比較 / 単体テストのみ / 検証しない
  [スケッチ] general-purpose へ委譲（references/procedure.md の手順）
      → list_query.go / list_query_test.go、テストケース 4 件、❓ 1 件
  [レビュー] critical-analyst / general-purpose を並列起動
      → Major 1 件（ゴールデンの取得経路が未定義）、Minor 2 件
  [修正] Major を修正、Minor 1 件は見送り
      → commit: sketch: add list query stubs / fix golden fixture path

  ## ゲート: スケッチの提示

  検証方針（list_query_test.go 先頭）:
    完了の定義: 1000 件で P95 < 500ms、出力は変更前と一致
    保証: 記述したケースの入出力とゴールデン一致 / 非保証: 実データ分布での性能
    強度確認 要: TestListItems_GoldenMatch

  | 完了の定義 | 対応するテストケース |
  |---|---|
  | P95 < 500ms（1000 件） | BenchmarkListItems_1000 |
  | 表示内容と並び順が一致 | TestListItems_GoldenMatch |

  - 残った ❓（判定を求める）: なし
  - 残った ❓（既定を選んだ）: ゴールデンの取得元は変更前の本番応答
        対抗案のテスト用固定データより、実データ分布のずれを拾えるため。実物で判定します
  - 見送り: 命名の統一（スコープ外）

  → スケッチをレビューしてください。承認後に /implement-feature で実装へ進みます
```
