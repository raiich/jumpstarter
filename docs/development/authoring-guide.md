# Authoring Guide for Skills / Agents / Instructions

Conventions for editing skills, agents, and rule files under `claude-home/`. This guide lives outside the
mounted assets, so skills cannot link to it. The target environment is Claude Code.

## Template Purity

`claude-home/` is the body served as `~/.claude` — bind-mounted in the dev container, or symlinked there. The
authoring test: "Would this make sense in any repo developed with these assets as `~/.claude`?" If no, it doesn't
belong in `claude-home/` — jumpstarter-specific facts (the maintainer's directory layout, internal mirrors, etc.)
go to the root `CLAUDE.md`, `docs/development/`, or user-home memory. The test applies inside skills as well:
`SKILL.md` bodies and `references/` must not assume any jumpstarter-repo-specific structure.

## File Responsibilities

Each skill lives at `claude-home/skills/<name>/` and contains:

| File (path under `claude-home/skills/<name>/`) | Write here                                                         | Don't write here                                        |
|--------------------------------------------|--------------------------------------------------------------------|---------------------------------------------------------|
| `SKILL.md`                                 | Skill policy, flow, principles, with concrete tool names inline    | Bulky support material (→ `references/`)                |
| `references/*.md`, `*-mode.md`, etc.       | Supplementary docs split by concern (templates, decision criteria) | The skill's main flow                                   |
| `README.md`                                | User-facing usage examples (concrete invocation samples OK)        | Internal specifications                                 |

## Frontmatter and Invocation Control

`disable-model-invocation: true` restricts a skill to `/name`. It also removes the skill from every path that
has no user to type it: Claude cannot reach it from another skill's flow, it is not preloaded into subagents,
and a scheduled task naming it as the prompt does not run it ✅. A skill meant to run unattended (an autonomous
pass, a scheduled loop) must therefore not carry the field. Invocation stays steered by `description` alone
(see [Writing `description`](#writing-description)); the body's 起動条件 section constrains what the skill does
once started, not whether it starts. Pair such a skill with `disallowed-tools: AskUserQuestion` so it records
and stops rather than blocking on a prompt nobody will answer ✅.

`context: fork` runs the skill body in its own subagent context: the content becomes the prompt and `agent:`
picks the execution environment. A backgrounded fork applies its edits outside session checkpoints, so
`/rewind` does not undo them; set `background: false` when the caller must stay in the checkpoint stream ✅.

## Delegating a Phase to a Subagent

A subagent carries no conversation history and cannot ask the user anything, so a delegation prompt has to
hand over the whole input: what was decided, which procedure file to follow (by path — the subagent reads the
file rather than invoking a skill, which also sidesteps `disable-model-invocation`), the boundaries, the
completion condition, and what to report.

When the delegating skill is the one named after the work — an orchestrator that gathers requirements,
delegates, reviews, and gates — point the prompt at a worker `references/procedure.md`, not at the
orchestrator's own `SKILL.md`. The self-reference would hand the subagent the review and gate phases it must
not run. That procedure file is the one supplementary file that cannot inherit terminology from `SKILL.md`:
the subagent reads only it.

Naming what to leave *out* of the report is the lever that keeps the parent's context small — without it the
subagent returns its whole working narrative.

## Scheduling an Unattended Run

Cloud routines execute against a fresh clone and cannot read the local machine ✅, so a pass that reads
`~/.claude/repos/` or the working tree has to start from a local scheduler. `/loop` and the session cron tools
keep their jobs in the session, and a recurring one expires seven days after creation ✅, so they need the
session open; a desktop scheduled task or a system cron calling `claude -p` does not. `-p` starts in `default`
permission mode (spelled `manual` as an alias), which prompts ✅, so an unattended pass must pass
`--permission-mode` explicitly or it stalls on the first prompt.

## `references/*.md`

`references/` holds **on-demand support material** that a skill loads when a phase needs it. The aim is to stabilize
agent behavior against missed perspectives (e.g., testing depth, error handling, public-API stability, observability)
and against training-data tendencies (e.g., over-confident assertions, scope creep, self-checking tests with the
implementation).

### File-type taxonomy

A `references/` file falls into one of three types. Mixing types in one file makes it hard for an agent to know
*how* to apply the content. Keep the type uniform within a file; if a file drifts to two types, split it.

| Type                | Body shape                                                       | Example                                                                                                                  |
|---------------------|------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------|
| Perspective         | List of "what to consider" / "what to check" — no ordering       | `sketch-feature/references/missable-checklist.md`                                                                       |
| Decision criteria   | Trade-offs and selection guidance for choosing among alternatives | `sketch-feature/references/verification-strategy.md`                                                                    |
| Procedure / process | Ordered steps to follow when a specific condition triggers       | `sketch-feature/references/derive-perspectives.md`, `root-cause-analysis.md`                                            |

Perspective and procedure are both common. A large perspective *catalog* — mostly items the agent already produces
unprompted — is better expressed as a derivation procedure (how to enumerate what matters for the code at hand) plus a
compact perspective file holding only the easily-missed long tail; `sketch-feature/references/derive-perspectives.md` +
`missable-checklist.md` is the canonical split. Decision criteria and procedures otherwise appear when an entry-point in
`SKILL.md` needs a self-contained block that would bloat the body. If you find yourself writing perspective +
procedure + templates in one file, split by type.

### File layout

Every file begins with a single header block so an agent arriving via concept search can triage without reading the
body:

1. **Opening line — purpose and trigger.** One sentence stating what the file covers and the phase / task that loads
   it. Combining the two ("テストケース設計・テストコード作成・テストレビュー共通の観点集") is the common shape;
   purpose alone is fine when the trigger is implied by the topic
2. **Related-files block (when part of a cluster).** Files sharing a skill's `references/` directory usually overlap
   in subject. Right after the opening line, add 1–2 lines naming sibling files and the explicit boundary so an
   agent landing here doesn't re-derive what neighbors already cover. Two pieces compose this block:
   - Redirect to siblings: `観点の導出は [derive-perspectives.md](derive-perspectives.md)、エージェント特有の落とし穴は [agent-pitfalls.md](agent-pitfalls.md) を併用します。`
   - Explicit scope exclusion: `本ファイルはテスト設計・実装レビュー時の具体的観点に絞ります。`

   Single-file references (no siblings) skip this block.
3. **Minimum set (when the body exceeds ~80 lines).** Open with 1 sentence framing what's mandatory regardless of
   task (e.g., `対象タスクに関わらず、まず以下を確認します。網羅は <条件> に該当する場合のみ行います。`). Follow with
   3–5 bullets in the form `**ラベル**: 一行説明（→ 「節名」節）`. Sections in the body that apply only on specific
   triggers (e.g., 非機能テスト, 言語別チェック) are marked *conditional* so an agent skips them by default. See
   `sketch-feature/references/testing.md` as a canonical example
4. **Body.** Sections grouped by sub-topic, headed by search-friendly vocabulary

### Maintenance policy

- **No frontmatter.** Loaded on demand via file-path link; no `applyTo` / `description` is needed
- **No section numbers.** Numbering breaks every time a section is added, removed, or reordered. Use heading text and
  in-file anchors for cross-references. Exception: procedure-type files may number the ordered steps themselves
  (e.g., `## 1. 直接原因の特定`) since the step order is intrinsic to the content
- **Granularity.** Keep each entry to a single perspective. Perspective files default to prose, bullets, or lookup
  tables. Inline code snippets stay rare and minimal; long procedures or worked examples belong in their own file
- **Size guidance.** Aim for ≤ 150 lines per file — beyond that an agent either full-reads (cost) or falls back
  to the minimum-set block. Files over 200 lines are split candidates, except a large perspective catalog, which
  is re-expressed per the taxonomy note above rather than split
- **Handling duplication.** When similar perspectives appear across files, keep the shared method in the derivation
  procedure (e.g., `derive-perspectives.md`) and restrict perspective files to the easily-missed long tail
- **Naming.** kebab-case. Within a skill's `references/`, bare topic words (`security.md`, `testing.md`) suffice —
  the skill name already groups them, so the topic-prefix convention used under `claude-home/references/` is unnecessary
- **Adding.** Check that the new heading is not semantically duplicating an existing one and that several proposed items
  cannot be consolidated into one perspective
- **Removing.** Search for cross-references from other files before deleting
- **Searchability.** File names and headings use search-friendly vocabulary so an agent can jump to the relevant chapter
  directly

Place files under the skill that most naturally consults them. Cross-skill reference is allowed (relative path); when
the same perspective is needed from multiple skills, keep it in one location and link.

## Rule Files (`claude-home/rules/`)

Files under `claude-home/rules/*.instructions.md` are always loaded into every conversation via the global instruction
mechanism. Unlike `references/*.md`, each rule carries `applyTo: "**"` (plus a short `description`) frontmatter;
Claude ignores `applyTo` and loads the rule globally regardless. Skill content references rules by concept
(e.g., "セルフレビュー", "記法・文体"), never by file path — see
[Link rules (skill isolation)](#link-rules-skill-isolation).

### Terse is necessary but not sufficient — make rules verifiable

An always-loaded rule earns its cost only if an agent can hold output against it. A vague directive ("be
concise", "stay consistent") can't be confirmed or refuted. Write rules a reviewer can check a span against and
call pass/fail:

- **Pair policy with signature.** Each concern carries both *how to write* (方針) and *how to verify and fix a
  deviation* (検証と修正: a scannable check paired with its fix), co-located so the verifiable form is tightened
  in one place. `writing-style.instructions.md` is the canonical example. The two headings are slots, not
  formatting: an addition without a checkable form leaves one visibly empty, and the policy line is what lets a
  reader generalize past the listed signatures — so a compression pass must not fold them into a single list.
- **Keep the gate.** A `## セルフチェック` section carries the loop (応答送信前に確認する。いずれかが「未」なら修正して
  再確認する) plus only the checks that add a detection method or a fallback action beyond the policy above.
  Folding it into a `送信前:` bullet drops the loop and hides the gate among policy items.
- **Signature, not adjective.** A checkable rule names something to scan for — a phrase, structure, or marker
  (`なぜなら`, `〜しますか`, a 3-column table) — not an end-state quality word.
- **State the procedure, not the symptom.** For a check that needs judgment, name *how to detect* — what to
  inspect, what to compare against (the user's input, the requirements, the placeholder set), and how to decide —
  not the policy restated in the negative. "avoid X → if X, remove" carries no method and lets violations through;
  "compare the output against the user's input; delete wording that leaked in" is checkable.
- **Route the residual to an independent pass.** Qualities no signature catches (overall brevity, fit with
  surrounding prose) stay in the policy rule and go to a reviewer other than the generation that wrote the text
  (separate agent / session; see `sketch-feature/references/verification-strategy.md`). Don't force them into a
  brittle pattern or pretend they are mechanical.
- **State the scope.** A signature passes against a concrete span; file- or PR-level qualities are the residual,
  not a per-span check. Say which a rule targets so "this span passes" ≠ "the whole reads fine".
- **Offload a finite signature to a hook.** A fixed string set or small regex (flagged-word lists) moves to a
  `PostToolUse` (Write|Edit) hook over a `claude-home/references/` word list, leaving only the semantic residual (is
  the rewrite natural?) in self-review. Pattern: `claude-home/hooks/check-wording.sh` + `references/writing-word-check.md`.
  Gotchas: the hook runs after the write, so it is advisory (`exit 2` feeds the message back, not a block); a
  missing list reports rather than passing silently; a file that must quote the flagged words as examples (the
  word list, the style rule) is opted out by path inside the hook, so the rule files carry no in-file marker.

## References under `claude-home/references/`

On-demand reference material shared across rules and skills (vocabulary tables, severity classifications, writing
examples, terminology guides). Not loaded into context unconditionally — read when a rule or another root reference
links to it, or when an agent concept-matches the topic from inside a skill.

Three placement locations:

- `claude-home/rules/*.instructions.md`
  Must influence every response (style, review, no-sycophancy). Always loaded into context.
- `claude-home/skills/<name>/references/*.md`
  Only meaningful inside the owning skill (perspective checklists, mode-specific templates).
- `claude-home/references/*.md`
  Shared across rules/skills, or vocabulary / lookups needed only in specific authoring spots.

### Link rules (skill isolation)

Skill assets stay decoupled from rules and root references so a skill can be copied or extracted from the template
without dragging in cross-cutting paths. Rules and root references form their own link graph.

#### ❌ Forbidden — skill isolation

- `claude-home/skills/<name>/**/*` → `claude-home/rules/*`
- `claude-home/skills/<name>/**/*` → `claude-home/references/*`

Use concept-name references instead (see below).

#### ❌ Avoid — target already in context

The target is already loaded into context, so a file-path link adds noise without adding signal.

- `claude-home/references/*` → `claude-home/rules/*`

#### ✅ OK

- `claude-home/rules/*` → `claude-home/rules/*`
  Both targets are always-loaded, but the link helps maintainers see the relationship and keeps the resolution explicit for the agent. The token cost is small.
- `claude-home/rules/*` → `claude-home/references/*`
  Rule pulls in shared vocabulary or lookup.
- `claude-home/references/*` → `claude-home/references/*`
  Root references can cross-link freely.
- `claude-home/skills/<a>/**/*` → `claude-home/skills/<b>/references/*`
  Perspective sharing across skills (see cross-references section below).

When a skill needs the content of a rule or root reference, reference it by **concept name** (the heading or topic
phrase, e.g., "レビュー深刻度基準", "語彙のトーン", "「技術」とツール/サービスの区別")
and leave path resolution to the agent. The vocabulary itself (e.g., `Critical / Major / Minor / Info`) may be
inlined at the point of use when the reader needs only the labels rather than the full reference.

Do **not** introduce repo-external lookup mechanisms (the agent's `memory/` directory, `agent-memory-local/`, etc.)
to compensate for the missing path. Only the tracked tree is the template; the runtime state beside it is per-user,
unreviewed, and absent on a fresh clone, so assets must stand on the tracked tree alone.

### Authoring conventions

Directory-local conventions (no index file, one topic per file, no frontmatter, opening trigger line, no principle
restatement, naming) live in `claude-home/references/CLAUDE.md`, which loads when editing there.

## `SKILL.md` Body

- Write concrete Claude Code means (tool names such as `AskUserQuestion`, subagent types such as `Explore`) directly
  in the body at the point of use — a means stated only once away from its step is easy to skip past
- **Within the same file**, link the same concept only once (at first occurrence or in an upfront definition). Repeating
  the link in every cell of a table or in successive bullets is noise. A closing index section (e.g., 参照する観点)
  may re-link files already linked inline — it serves lookup, not first contact
- **Supplementary files** in the same skill (`*-mode.md`, `references/*.md`, etc.) inherit terminology from `SKILL.md`.
  Don't restate concrete means for concepts already defined there unless the supplementary file introduces a new term
- **Overview vs procedure**: the top paragraph (before any `##` heading) states *what the skill is* — purpose, scope,
  output artifacts. Do not embed procedural detail (the order of steps, where user confirmation occurs, how phases
  interact) in the overview — that belongs in the 手順 sections. Procedure stated in both places duplicates content
  and makes the overview hard to skim. The overview should answer "what is this skill," not "how does it run"

## Approval Gates in Skill Flows

A confirmation point in a flow (承認ゲート) costs the user a round-trip — roughly the same as one correction issued
after seeing the result. Default to **fix-afterward**: produce the deliverable, report what was assumed, and let the
user correct it in one pass. Add a gate only when:

- A wrong guess propagates into many correction rounds (e.g., an unverified premise the whole result rests on), or
- The action is destructive or irreversible.

The design skills therefore gate only on `❓` assumptions and just before irreversible operations, then run to
completion. Weigh any new gate against fix-afterward by this test. A skill that ships downstream restates this guard
in its own body.

The test decides whether a gate exists, not whether it fires: once placed, a gate stops on every pass, including one
where nothing needs judging. Where the gate doubles as a skill boundary (below), that stop is also what hands the next
segment its starting point.

### Gates as skill boundaries

A gate that always stops is also where the user's session tends to end — they read the presentation, decide,
and often clear the context before answering. A flow carrying more than one such gate therefore splits into
one skill per gate-to-gate segment. Each segment locates itself from the artifacts the previous one left
behind (stubs, unimplemented markers, test results, commits) instead of conversation history, so give it a
再開 section naming those artifacts. The segment ends by presenting and pointing at the next skill; it does
not invoke it.

## Skill `README.md` Body

`README.md` ships with `claude-home/` and is user-facing — it shows what the skill is and a concrete invocation sample.
Follow this shape:

- `# <Display Name>` (one-line title)
- An overview paragraph immediately after the title — one or two short sentences describing what the skill is, ending
  in a noun that names the skill (in JA: `...スキル`). The overview lives here and only here
- `## 実行例` containing a fenced block with `❯ /<name> <example argument>`, an `● <agent intro line>`, and an indented
  output sample. Put no prose between the heading and the fenced block
- For multi-mode skills, split the section into `### <mode name>` subsections, each holding its own fenced block

Keep examples concrete but generic — template purity applies, so don't encode jumpstarter-specific scenarios.

## YAML Frontmatter

- Do not write `tools` / `allowed-tools` — narrowing is unneeded under devcontainer + auto/edit mode
- `description` is the auto-invocation matcher — see [Writing `description`](#writing-description)
- `name` is required on skills and must match the directory name

## Where to Put What

Decide based on which phase you want to affect.

- **Invocation decision** (before the skill starts): only the frontmatter `description` is read — trigger
  conditions belong there
- **Post-invocation behavior**: write directly in the `SKILL.md` body
- **`references/`**: only read when the body explicitly references them; has no effect on invocation. Split off only
  when multiple skills share the reference or the body has grown too large

## Writing `description`

`description` is the **auto-invocation matcher** — it sits in the system prompt and is read on every user turn. Every
line is permanent context overhead, so treat it like a description gate: each line must help decide whether the skill
fires.

### Step 1: decide auto-invocation vs explicit-only

Before writing the description, decide whether auto-invocation is needed at all:

- **Auto-invocation**: the user may invoke without typing `/<name>`. The skill must match natural-language prompts (
  e.g., "rename X" → `fix-well`).
- **Explicit-only**: the skill is heavyweight, costly, or only useful with specific arguments / commands (e.g., a
  multi-agent thinker, a URL-driven importer). Set `disable-model-invocation: true` and write a single short sentence —
  the user types `/<name>` to invoke.

- **Unattended-reachable**: the skill has to start with nobody typing anything (a scheduled task, a `claude -p`
  run), so it cannot carry `disable-model-invocation`. Write the description as for explicit-only, naming the
  artifact it consumes rather than a task shape, so ordinary prompts do not match it.

Auto-invocation is opt-in. If natural-language matching brings little value, prefer explicit-only to avoid false
positives and description bloat.

**Caveat — inter-skill calls**: `disable-model-invocation: true` also removes the skill from the Skill tool (see
[Frontmatter and invocation control](#frontmatter-and-invocation-control)), so a skill meant to be invoked from
another skill's body must not set it. To still suppress auto-fire, either leave the field unset and keep the
description to one short sentence, or have the caller link to the callee's `SKILL.md` by file path (e.g.,
`[callee-skill](../callee-skill/SKILL.md) を読んで...`) — the caller's Claude reads and follows the file regardless
of `disable-model-invocation`.

### Step 2: write the description

For an auto-invocable skill, include:

- **Purpose** (required): what the skill achieves, in one short clause
- **Trigger conditions** (required): which prompts / situations should activate it, with concrete keyword examples
- **Non-trigger conditions** (recommended when ambiguity exists): tempting but should not activate. Add this when
  trigger keywords overlap with another skill or with a "default" workflow; omit when the trigger is self-evident

For an explicit-only skill, one short sentence describing what it does for the user typing `/<name>` is enough. Do
**not** restate "explicit-only" / "no auto-fire" / 「明示呼び出し専用」 in the description text —
`disable-model-invocation: true` already conveys that to the matcher. Also drop trigger / non-trigger examples
(e.g., 「発動: ...」 / 「非発動: ...」): they steer auto-invocation, and the matcher is disabled.

### Step 3: remove execution detail

Every remaining line must help auto-invocation matching. After drafting, delete:

- Implementation steps (verbs describing what the skill does: "creates X", "outputs Y", "performs Z")
- Output file names, internal phase names, or other post-invocation behavior
- Effect / outcome statements ("prevents the user from coming back with X", "saves Y rounds") — they describe results,
  not triggers
- Restating the purpose in multiple ways

Test for each line: "If I deleted this line, would the matcher miss prompts it should catch, or catch prompts it
shouldn't?" If neither, delete the line.

Example:

> For change requests ("fix it", "rename", "unify"), consider impact scope, similar issues, and consistency with
> callers and docs, pinning the interpretation down first when the request is ambiguous. Also covers fix-style
> instructions issued during feature work or review. Does not trigger for knowledge questions or new creation from
> scratch.

## Auto-Invocation and Explicit Invocation

Skills auto-invoke on a `description` match; explicit invocation uses `/<name>`. Notes when writing:

- **Don't call it "slash command"** — that term refers to built-ins (`/login`, `/clear`, `/help`, etc.) and conflicts
  with skill `/<name>` invocation
- **Avoid hardcoding the skill's own name** — renames cause drift. In internal docs, write
  `/<name>` as a placeholder
- README usage examples may use the concrete name (for copy-pasteable demos)
- Exception: literal marker strings a skill stamps into generated output (e.g.,
  `"implement me (generated by sketch-feature skill)"`) keep the concrete name — they identify the generator, and a
  rename updates them deliberately

## Cross-Skill References

Use these mechanisms to reference other skills:

- **File reference**: relative-path link like `[asking principles](../fix-well/references/ask-the-user.md)`.
  Renames are followed by updating the path
- **`/<name>` invocation**: when describing "call another skill" in a skill's internal docs, write the `/<name>` form
  or pair it with a file-path link rather than hardcoding a concrete name

Additional constraints:

- Don't introduce concepts foreign to the skill in the `SKILL.md` summary or body without context
- In any file under `claude-home/skills/` (`SKILL.md` or supporting `.md`, **including YAML frontmatter such as
  `description`**), don't reference another skill by name unless there's a call relation or a clear file dependency.
  When you want a `description` to express a trigger boundary against another skill, describe what *this* skill does
  and doesn't fire on — don't name the other skill (e.g., 「個別箇所の修正指示は発動しない」, not 「(fix-well
  が優先)」)

### Reference direction: depended-on skills stay caller-agnostic

A skill that is depended on by other skills must **not** name those callers in its own `SKILL.md` /
supplementary `*-mode.md`. Caller lists rot every time a new caller appears or an existing one is renamed; the caller
side already links forward, so the depended-on side does not need a mirror reference.

- ❌ Bad — `sketch-feature/SKILL.md` lists `kaizen` / `hyper-think` / `import-best-practices` as "skills that consult my references"
- ✅ Good — each caller links to `sketch-feature/references/*.md` from its own files; `sketch-feature` stays caller-agnostic

Apply this even when the caller list looks stable. The goal is that a depended-on skill can be invoked, replaced, or
copied into another project without dragging in caller assumptions.

### `references/*.md` cross-references are explicitly allowed

`references/*.md` files manage **one concern per file** and are designed to be shared. Cross-skill references that
target `references/*.md` are allowed regardless of the runtime call direction — this is the intended sharing
mechanism for shared references.

- ✅ `hyper-think/review-mode.md` → `sketch-feature/references/derive-perspectives.md` (reference reuse, not entry-point call)
- ✅ `kaizen/SKILL.md` body → `sketch-feature/references/verification-strategy.md` (reference reuse, not entry-point call)
- ❌ `kaizen/SKILL.md` body → `sketch-feature/SKILL.md` body (entry-point coupling, not a reference share)

The single-concern-per-file structure makes `references/*.md` stable link targets. The "stay caller-agnostic at
the entry point" rule above still applies to `SKILL.md` / `*-mode.md` bodies.

### A shared step reference states caller precedence

A `references/*.md` describing a step several skills run at the same point in their flow (review, commit, report)
is also reachable from a phase that already performs that step — a review phase whose fix step links the same file
re-enters review. Such a file opens by naming which policy wins: the caller's, when it is invoked as part of one.
`fix-well/references/finish-changes.md` is the example — the skills that review before their gate reach it through
`fix-well`'s own flow, so it states that a caller's review and approval policy takes precedence.

## Review Checklist

When editing or reviewing PRs. Each row below is a checkable `Aspect → Check` item, so a change can be
confirmed pass/fail:

| Aspect                     | Check                                                                                                                           |
|----------------------------|---------------------------------------------------------------------------------------------------------------------------------|
| Frontmatter                | No `tools` / `allowed-tools` slipped in                                                                                         |
| Self-references            | The skill's own name is not hardcoded in its internal docs, bar a delegation prompt's `references/procedure.md` path and a literal marker it stamps into generated output |
| Reference direction        | Depended-on skills don't name their callers in `SKILL.md` / `*-mode.md`; `references/*.md` cross-refs are OK in both ways       |
| `description`              | (1) auto / explicit-only / unattended-reachable decided; (2) purpose + trigger only, no execution detail; (3) non-trigger added when ambiguity exists |
| Flow gates                 | Confirmation points earn their place via multi-round correction cost or irreversibility; otherwise fix-afterward                |
| Gate segmentation          | A flow with multiple always-stop gates splits one skill per segment, each with a 再開 section naming the artifacts it reads      |
| Delegation target          | An orchestrator's delegation prompt points at a worker `references/procedure.md`, not at its own `SKILL.md`                      |
| Delegation prompt          | The prompt carries input, procedure path, boundaries, completion condition, and what to leave out of the report                  |
| Unattended invocation      | A skill reachable with no user typing carries no `disable-model-invocation` and sets `disallowed-tools: AskUserQuestion`         |
| Unattended scheduling      | A pass reading local state starts from a local scheduler, and a `claude -p` call passes `--permission-mode`                      |
| Terminology                | "Slash command" used only for built-ins, not for skill `/<name>`                                                                |
| Impact scope               | When renaming identifiers / paths, references (links, examples, other skills) follow                                            |
| Rule application           | Relevant `claude-home/rules/*.instructions.md` and `claude-home/references/*.md` are applied to the edit itself                         |
| Skill isolation            | No file-path link from skill assets to `claude-home/rules/*` or `claude-home/references/*`; concept-name references used instead        |
| Reference dedup            | A `claude-home/references/*` linked from a rule adds examples / tables / edge-case rulings, not a restatement of the rule's always-loaded principle |
| Rule verifiability         | Each new/edited `claude-home/rules/*` constraint is a scannable signature (→ 確認 → 直す) or is split into policy + self-review; no vague aspiration left as the operative rule |
| Shared step reference      | A `references/*.md` naming a flow step reachable from a phase that already runs it opens by saying which policy wins |
| Convention verifiability   | A convention added to this guide is checkable (signature / `Aspect → Check` / grep) with a matching row here — not a prose-only aspiration |

## Runtime Placement (dev container)

How tracked `claude-home/` assets reach Claude Code at runtime, and the authoring rule that follows.

- Claude Code auto-loads user-level assets from `~/.claude` (`CLAUDE.md`, `rules/`, `skills/`, `agents/`,
  `commands/`, `output-styles/`, `settings.json`) in every project; `CLAUDE_CONFIG_DIR` relocates the whole
  directory ✅. The dev container bind-mounts this template's `claude-home/` at `~/.claude`
  (`.devcontainer/docker-compose.yml`), so downstream repos need no per-repo copy and runtime
  changes land in the checkout; runtime state there stays untracked via `.gitignore`.
- A git worktree needs no `.claude` of its own — user-level `~/.claude` reaches it too, so
  `claude-home/bin/worktree` leaves the checkout's `claude-home` untouched. A symlink displacing a tracked one
  would make git report the whole directory as deleted and route edits to the link target's branch ✅
- `claude-home/settings.json` command paths (hooks, statusline) are run through a shell, so they name the
  config dir as `"${CLAUDE_CONFIG_DIR:-$HOME/.claude}/..."` ✅ — a literal `~/.claude` resolves from `$HOME`
  and misses a relocated config dir.
- Path references in `claude-home/` content distinguish the two locations: `~/.claude/...` names the shared
  runtime location; `.claude/...` names files in a repo tree. Check: each
  hit of `grep -rn '.claude/' claude-home --include='*.md'` without the `~/` prefix means a repo tree, not the
  runtime location.

Dev-container architecture (networking, ssh access, local features) is documented in
`.devcontainer/CLAUDE.md` and its subdirectory `CLAUDE.md` files.

## Verification

When adopting new frontmatter fields or tools, verify against the official Claude Code docs via web fetch and mark
unverifiable items with `❓` (the `import-best-practices` skill caches the docs map).

## Related Files

- `claude-home/skills/*/SKILL.md`: examples of skill bodies
