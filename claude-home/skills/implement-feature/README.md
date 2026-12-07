# Implement Feature

未実装マーカーが残るスタブを、ユニット単位の TDD で実装に変え、レビュー・検証を通して受け入れゲートまで運ぶスキル。TDD ループはサブエージェントへ委譲し、進行役は判断とゲートだけを保持します。

## 実行例

```
❯ /implement-feature registry のスタブを実装して

● implement-feature を実行します。実装 → レビュー → 検証 の順に進めます。

  [実装] general-purpose へ委譲（references/procedure.md の手順）
      → 未実装マーカー 5 件が 0 件に、registry.go / registry_test.go、全テスト green
  [照合] git diff --stat が「触るパス」の宣言に収まることを確認
  [レビュー] critical-analyst / general-purpose を並列起動
      → Major 0 件、Minor 2 件（1 件修正、1 件見送り）
  [検証] go test ./... pass
         強度確認: Registry.Add の重複判定を壊す → TestAdd_Duplicate が失敗 → 復元して再実行

  ## ゲート: 受け入れの提示

  | 完了の定義 | 検証手段 | 結果 |
  |---|---|---|
  | 同名の登録を拒否する | TestAdd_Duplicate | pass（強度確認 済） |
  | Close 後の操作はエラー | TestClose_ThenAdd | pass |

  - 差分の読み順: registry.go（契約）→ registry_test.go（ケース）→ 呼び出し側の差し替え
  - スケッチで既定を選んだ ❓: 名前の大文字小文字を区別する
        `registry add Foo` の後に `registry add foo` が通るかで確認できます
  - 動作確認（自動化しない検証）: 起動して `registry list` の並び順を目視

  → 受け入れをレビューしてください。承認後に検証方針ブロックを畳んでコミットします
    NG は戻り先（スケッチか実装か）を案内します
```
