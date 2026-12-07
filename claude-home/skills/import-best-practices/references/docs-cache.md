# 公式ドキュメントのキャッシュ

Claude Code の公式ドキュメントを `.local/claude/cache/` に置いて読む手順。機能仕様を公式ドキュメントと照合するときに従う。

1. 読むページのキャッシュを `Read` する。入口は目次: `.local/claude/cache/claude_code_docs_map.md` ← `https://code.claude.com/docs/en/claude_code_docs_map.md`
2. `fetched_at` が 7 日以上前か、未取得なら `curl -sL <URL>` で取得し、`---\nfetched_at: YYYY-MM-DD\n---` のフロントマターを付けて `Write` する。本文は要約せず、ファイル名は URL の末尾のままにする
3. 目次から関連する個別ページを選び、同じ手順で読む
