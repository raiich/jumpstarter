# Workspace Image

Dockerfile for the container the agent develops in. It stays minimal: toolchains and tools come in as
`devcontainer.json` features. Before adding a layer here, prefer a local feature — this Dockerfile
reaches only this repo's container, while features are copyable into other repos (see
[../features/CLAUDE.md](../features/CLAUDE.md)).
