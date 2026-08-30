# Jumpstarter (Development Instructions for This Template Repository)

Development guide for this template repository itself. The edit target is `claude-home/`; authoring
conventions live in
[docs/development/authoring-guide.md](docs/development/authoring-guide.md).

## Language

Markdown under `claude-home/` and `bin/README.md` is Japanese; shell scripts carry English comments. The root
`CLAUDE.md`, `.devcontainer/**/CLAUDE.md`, and `docs/development/*.md` are English.

## Conventions

- `claude-home/rules/*.instructions.md` apply to every file in this repository, including `claude-home/`
  itself and the rule files.
- `claude-home/` is mounted as user-level `~/.claude` in the dev container — edits take effect in live
  sessions.
- When a session surfaces a convention meant to apply beyond the current edit (a frontmatter rule,
  authoring pattern, or verified gotcha), append it to the authoring guide so future sessions don't
  re-derive it.
