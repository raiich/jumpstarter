# Sketch Feature

機能の追加・改修の要求を、公開境界のスタブへ起こすスキル。スタブ作成はサブエージェントへ委譲し、進行役は判断とゲートだけを保持します。

## 実行例

```
❯ /sketch-feature 確保したリソースをまとめて解放したい

● sketch-feature を実行します。

  [調査] 既存の解放処理の呼び出し経路とテスト基盤を確認
  [入力の提示] 完了の定義・検証手段・スコープを推定して提示（❓ があれば了承待ち）
      → 検証手段: ユニットテスト
      → スコープ外: 解放順序の指定、個別解放

  [スケッチ] general-purpose へ委譲（references/procedure.md の手順）
      → registry.go / registry_test.go、テストケース 3 件、❓ 1 件
  [レビュー] critical-analyst / general-purpose を並列起動
      → Major 1 件（Close 後の Add の扱いが未定義）、Minor 1 件
  [修正] Major を修正、Minor は見送り
  [コミット] スタブとテストスタブを 1 コミットに

  ## ゲート: スケッチの提示

  検証方針（registry_test.go 先頭）:
    完了の定義: 登録した Resource が Close で全て解放され、最初のエラーが返る
    非保証: 並行 Add / Close
    自動化しない検証: なし

  | 完了の定義 | 対応するテストケース |
  |---|---|
  | 全て解放される | TestRegistry_Close_ReleasesAll |
  | 最初のエラーが返る | TestRegistry_Close_FirstError |

  - 残った ❓（既定を選んだ）: name の大文字小文字を区別する
        `Add(Foo)` の後に `Add(foo)` が通るかで確認できます
  - 見送り: 命名の統一（スコープ外）

  → スケッチをレビューしてください。承認後に /implement-feature で実装へ進みます
```
