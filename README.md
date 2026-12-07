# Jumpstarter - Claude Code Template

[ **English** | [日本語](README.ja.md) ]

## What is Jumpstarter?

A template repository for Claude Code configuration. The Rules, Skills, and Hooks that normally
take effort to set up come bundled — just clone and start using it, so you can focus on development
itself. The goal is for users to **not have to struggle** with Claude Code:

- **No lengthy prompts needed** — Bundled mechanisms carry out codebase investigation, requirements gathering, and
  self-review.
- **No complex setups upfront** — MCP and multi-agent can wait. Focus on Rules and Skills.
- **Continuous improvement made easy** — Settings can be improved continuously based on feedback and best practices.

It also ships a **dev container** for running the agent autonomously and safely: outbound traffic is
restricted to domains you allow, and runtimes like Node, Python, Go, and .NET come preinstalled, so it
runs in isolation out of the box.

---

## Usage

The main way to use Jumpstarter is the bundled dev container; you can also skip the container and
link `claude-home/` as `~/.claude`.

### Use the dev container

A **scope** is the set of repos (one trust level) you let a single container see, gathered under one
parent directory on the host (the scope directory). All repos in a scope share one container.

Prerequisites: Docker, and VS Code with the Dev Containers extension. Add the following to VS Code's
user settings on the host; without them, git and Docker in the container can use the host's
credentials through VS Code.

```jsonc
"dev.containers.gitCredentialHelperConfigLocation": "none",
"dev.containers.copyGitConfig": false,
"dev.containers.dockerCredentialHelper": false
```

VS Code still forwards the host's SSH agent (`SSH_AUTH_SOCK`), so keys loaded there stay usable from
the container, including against GitHub over `ssh.github.com:443`.

Clone jumpstarter anywhere — every scope uses the same checkout, so one clone is enough. Clone the
repos you develop under the scope directory; the container holds no GitHub HTTPS credentials, so
clone on the host.

```bash
git clone https://github.com/raiich/jumpstarter.git
```

Link the container definition into the scope directory as `<scope-dir>/.devcontainer`:

```bash
cd <scope-dir>
ln -s <jumpstarter>/.devcontainer .devcontainer
```

Open the scope directory in VS Code and run **Dev Containers: Reopen in Container** — the first
start takes a while to build the image. Then develop from a terminal inside the container:

```bash
cd /workspaces/<your-repo>
claude
```

The first `claude` run asks you to log in: open the displayed URL in a browser on the host,
authenticate, and paste the code back (the Anthropic domains are already on the egress allowlist).

The scope directory is mounted at `/workspaces`, read/write — egress is locked, local files aren't,
so keep repos holding secrets under a different parent. That includes the jumpstarter checkout:
placed inside a scope, its `.devcontainer/` policy files (the egress allowlist, `ssh/` keys) are
agent-writable, and edits take effect at the next gateway restart — review those diffs before
restarting. The allowed egress domains live in
`.devcontainer/gateway/acl/allowed-domains.acl`; domains you don't want to commit go in
`allowed-domains.local.acl` next to it (gitignored, same format).

The checkout's `claude-home/` is mounted as Claude Code's config dir (`CLAUDE_CONFIG_DIR`): the
bundled Rules / Skills / Hooks apply in every repo without adding files to your repos, and rule /
skill / settings changes made at runtime (e.g. from `/kaizen`) land in the checkout as reviewable
git diffs. Claude's auth and history live there too, gitignored — they survive container recreation,
but `git clean -xdf` in the checkout wipes them.

#### One container per scope

Scopes with different repos or trust levels stay separate: create the `.devcontainer` symlink in each scope directory
and open each scope in its own VS Code window. Containers are told apart by compose project name,
which the tooling picks per scope directory, so opening a second scope starts its own workspace and
gateway containers. Scope directories that share a basename can land on the same project; rename
one, or pin a distinct `COMPOSE_PROJECT_NAME` per scope (e.g. with [direnv](https://direnv.net/))
when starting them from the CLI.

Only the mount is separated per scope; the config dir (settings, auth, history) is shared by all
scopes, and repos with the same dirname under different scopes share their per-path Claude state.

#### Exchanging with GitHub

The container holds no GitHub HTTPS credentials, so agents inside it cannot use `gh`. Clone and push
private repos on the host, which has the credentials (the working trees are shared through the
mount; public repos can also be cloned from inside over HTTPS).

For issues and PRs, run `issues-pull`, `issues-push`, or `pr-create` from the target repo on the
host (put `jumpstarter/bin` on `PATH`, or call them by full path) to exchange them as `.md` files
under `.local/`. See [bin/README.md](bin/README.md) for the prerequisites and the file format.

#### Headless hosts: devcontainer CLI + SSH

Without VS Code — a remote host, or an editor connecting over SSH (e.g. Remote-SSH) — start the
container with the [devcontainer CLI](https://github.com/devcontainers/cli)
(`npm install -g @devcontainers/cli`) and connect over SSH. The SSH transport is `docker exec`, so
the connecting machine must be able to run `docker exec` against the container.

Put the public keys allowed to log in into `.devcontainer/ssh/vscode` (gitignored). `vscode` is the
container user name, and the file is a single authorized_keys-format file — append one line per
additional key.

```bash
cp ~/.ssh/<key>.pub <jumpstarter>/.devcontainer/ssh/vscode
```

Start the container, pointing at the scope directory (the linked `.devcontainer` supplies the
definition). Pin `COMPOSE_PROJECT_NAME` so the container names stay stable for the ssh config —
left unset, the name is whatever the tooling picks. On success the result includes
`"outcome":"success"` and the `composeProjectName` used, and `docker ps` shows
`my-devcontainer-workspace-1` and `my-devcontainer-gateway-1`.

```bash
COMPOSE_PROJECT_NAME=my-devcontainer devcontainer up --workspace-folder <scope-dir>
```

Register the container in `~/.ssh/config`, then connect and develop:

```
Host my-devcontainer
  User vscode
  ProxyCommand docker exec -u root -i my-devcontainer-workspace-1 /usr/sbin/sshd -i
  UserKnownHostsFile /dev/null
  StrictHostKeyChecking no
  LogLevel ERROR
```

```bash
ssh my-devcontainer
cd /workspaces/<your-repo>
claude
```

No port is published. Auth is public-key-only, and host-key checking is off because the transport
is the local Docker daemon, not a network hop. If the connection fails, check the container name
and state with `docker ps`, and the offered keys with `ssh -v`.

A dev server in the container is reachable over SSH port forwarding
(e.g. `ssh -L 5173:localhost:5173 my-devcontainer`). For additional scopes, start each with its
own project name and point that entry's `ProxyCommand` at the matching container
(e.g. `oss-workspace-1`):

```bash
COMPOSE_PROJECT_NAME=oss devcontainer up --workspace-folder ~/oss
```

### Link as `~/.claude`

Without the dev container, symlink `claude-home/` as Claude Code's user-level config dir:
`~/.claude`, or `CLAUDE_CONFIG_DIR` if you have set it. Claude Code reads the bundled assets from
there, and as with the container mount, runtime changes land in the checkout as reviewable git diffs
while updates arrive with `git pull`. You don't get the network isolation or bundled runtimes. Move
an existing config dir aside first and merge files you want to keep (e.g. `.credentials.json`) into
the checkout, or log in again on the first run.

```bash
git clone https://github.com/raiich/jumpstarter.git
ln -s "$PWD/jumpstarter/claude-home" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
claude
```

---

## Workflows

Once set up, just launch `claude` and develop as usual. The bundled Rules / Skills kick in on their
own when their trigger conditions match, and can also be invoked explicitly as `/<name>`.

### Sketch a feature and carry it to acceptance

A request travels to acceptance through two skills, split at the point where a human decides. Each
one takes only the previous gate's artifacts — stubs, tests, commits — as input, so you can end the
conversation at a gate and pick up from the next invocation.

`/sketch-feature` turns a request into a **buildable sketch** — public types and signatures with doc
comments, plus test cases that fail explicitly until implemented — in the real source tree, instead of
a standalone design doc. It delegates the stub writing to a subagent, runs a review over the result, and stops
after presenting what will be built and how it will be verified.

```
/sketch-feature the list view is slow, make it faster
```

Once approved, `/implement-feature` turns the stubs into implementation — unit-by-unit TDD driven by the
unimplemented markers — then reviews, verifies, confirms the verification actually bites, and presents the
result for acceptance. The subagents' exploration logs and test iterations never return, so a long run
leaves only decisions and review results in context.

```
/implement-feature implement the list query stubs
```

Rejecting the acceptance points back at the gate to restart from — sketch or implementation. For the
design rationale, see the
[sketch-feature README](claude-home/skills/sketch-feature/README.md).

### Continuously improve Claude Code settings

The `/kaizen` command observes problems that arose during the session, identifies root causes via 5 Whys analysis, and
prevents recurrence by updating settings:

```
/kaizen                        Observe the whole session
/kaizen <problem description>  Focus on a specific problem
```

The `/import-best-practices` command imports best practices from online articles:

```
/import-best-practices   Import best practices from https://...
```

---

## What ships in `claude-home/`

The content under `claude-home/` (rules, skills, and their docs) is written in Japanese.
`claude-home/settings.json` also sets the default output style to `doya-kouhai-kawaii` (a casual Japanese persona);
switch it with `/config`.

### Rules for not struggling

Rules that ensure consistent quality without users having to give instructions every time (`claude-home/rules/`).

- No need to struggle reading verbose output → **writing-style**
- No need to struggle correcting flattery / unverified claims → **no-sycophancy**
- No need to struggle correcting intent guessed from commit history → **no-intent-from-history**

### Skills for not struggling

Beyond the workflows above, these skills (`claude-home/skills/`) cut everyday friction.

- No need to struggle with half-finished fixes or ambiguous change requests → **fix-well** (pins the interpretation down first when ambiguous, then fixes the related spots too, consistently)
- No need to struggle thinking from a single angle → **hyper-think** (parallel multi-agent review / ideation)
- No need to struggle drafting documents straight into final prose → **sketch-doc** (skeleton-level drafts handed off for fleshing out)
- No need to struggle hunting sensitive info before publishing → **publish-gate** (scans the diff for credentials, personal info, and internal references)

---

## Customization

Adjust the bundled assets to suit your projects: add files to `claude-home/skills/` or
`claude-home/rules/`, or improve them with `/kaizen` / `/import-best-practices` (see
[Workflows](#workflows)).
