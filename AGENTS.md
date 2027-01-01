# Agent instructions

Greenfield [Den](https://github.com/denful/den) flake for AI agent harnesses,
AI tools, global agent rules and skills, standalone runnable agents, and
server-side agent services. Consumed as a flake input by
[zoldt/zen](https://github.com/zoldt/zen); see [README.md](README.md) for
exports, layout, and commands.

## Scope and boundaries

This repo owns AI harnesses, AI tool packages, global agent rules and skills,
shared MCP server definitions, standalone wrapped agent packages, and
server-side agent services. Put non-AI packages and generic modules in
`zoldt/packages.nix`, Neovim in `zoldt/nvim.nix`, host configs in `zoldt/zen`,
and secrets in `zoldt/secrets.nix`. Ignore `zoldt/agents.nix.old` unless
intentionally porting a feature into Den. Never add `zoldt/zen` as a flake
input.

## Core principles

- **One way to do each thing.** Follow these rules even when nearby code
  doesn't; update `AGENTS.md` in the same change when a rule changes.
- **Research upstream APIs before writing code.** Check actual public APIs,
  exports, and docs before writing custom wrappers or glue; prefer upstream
  options and helpers and say what you checked if nothing fits.
- **Code is the docs.** Put *why* in comments beside the code; keep
  `README.md` as an export/layout/command map and `AGENTS.md` for rules.
- **Names and formatting.** Use kebab-case for files, modules, aspects, and
  options. Format with `nix fmt` (`alejandra`).

## Look up current docs first

Check live docs via `.mcp.json` or upstream before guessing Den or upstream APIs:

- **Context7 MCP** (`https://mcp.context7.com/mcp`):
  - `/denful/den` — Den aspects, namespaces, policies, capture
  - `/denful/import-tree` — module tree auto-discovery
  - `/denful/flake-file` — declarative `flake.nix` generation
  - `/kyure-a/agent-skills-nix` — declarative agent skills
- **DeepWiki MCP** (`https://mcp.deepwiki.com/mcp`):
  - `denful/den`
  - `numtide/llm-agents.nix`
- **Official docs**: https://den.denful.dev

## Exported contract and Denful requirements

- **Published exports** (enumerated in [README.md](README.md)):
  - Den namespace `inputs.den.namespace "agents" true` (`flake.denful.agents.*`):
    `omp`, `rules`, `skills`, `mcp`, and `schema.conf`.
  - Standalone runnable wrapped agent package `packages.<system>.omp`
    (`nix run github:zoldt/agents.nix#omp`). Bake immutable config, global
    rules, skills, and MCP definitions into the wrapper; keep mutable auth,
    OAuth, and session state in `$HOME`. Never rely on `git-sync` or a mutable
    dotfiles repo.
  - AI tool packages via `packages.<system>.*` and `overlays.default`.
- **Denful module requirements**:
  - **Do NOT reuse Home Manager's `programs.*`** (`programs.mcp`,
    `programs.claude-code`, `programs.codex`, etc.) for MCP, skills, rules, or
    harnesses. Expose everything through the `agents` Den namespace
    (`flake.denful.agents`) and standalone wrapped packages.
  - No `homeManagerModules.default` or `.enable = true` booleans — inclusion in
    `includes` activates a harness (`[ agents.omp ]`, later
    `[ agents.claude-code ]`), and namespace merging in `zen` extends
    `agents.<harness>` or `agents.{rules,skills,mcp}` directly.
  - Never export `__functor`-based factories or non-context named-arg factory
    functions directly as top-level keys in `flake.denful.agents` (Den's
    `namespace.nix` strips `__functor` on import, and `coercedProviderType`
    treats named-arg functions as Den pipeline context bindings). Parameterize
    via `agents.schema.conf`, aspect custom submodules, or namespace merging.
  - Namespace-level `classes` merge automatically into `den.classes` on
    import; namespace-level `schema` (`agents.schema.conf`) is imported
    explicitly into `den.schema.conf` by `zen`.
- **Initial scope and empty-attrset stubbing**: Configure only `omp`
  (`agents.omp` + `packages.<system>.omp`) first to wire everything end-to-end.
  Stub every planned aspect and schema module as `{ }` (and `overlays.default`
  as `_final: _prev: { }`) so `zen` can wire them immediately without defensive
  shims.
- **Keep `numtide/llm-agents.nix`'s `nixpkgs` unfollowed** (no
  `inputs.nixpkgs.follows`) so builds hit the numtide binary cache.
- **MCP servers**: Declare shared MCP servers once under `agents.mcp` and wire
  them into each harness. Read tokens from environment variables
  (`Bearer ${VAR}`), never hardcoded.
- **Secrets**: Declare service-specific `sops.secrets.<name>` beside the agent
  NixOS service that reads them (never in `zen`), safely gated on `options ? sops`.
- **Declarative `flake.nix`**: Edit `flake-file.inputs` and run
  `nix run .#write-flake`; never hand-edit `flake.nix`.

```text
modules/
  dendritic.nix   # flake-file + den + agents namespace bootstrap, alejandra formatter
  defaults.nix    # shared defaults, agents.schema.conf, and { } stubs
  dev-shells/     # repo devShells
  rules/          # global agent rules (agents.rules)
  skills/         # agent skills wiring (agents.skills)
  mcp/            # shared MCP server definitions (agents.mcp)
  harnesses/      # wrapped agent harnesses (starting with omp) and standalone packages
  packages/       # AI tool packages and overlay entries
  services/       # server-side agent services
```

## Workflow and verification

- Stage new `.nix` files explicitly by name (`git add <file>`, never
  `git add -A`) — flakes only see Git-tracked files.
- Run `nix fmt` and `nix flake check` before pushing.
- Call reusable CI workflows from [zoldt/.github](https://github.com/zoldt/.github)
  pinned by commit SHA instead of duplicating workflow YAML.
- Land changes on `main` via pull requests on topic branches.
- Use non-interactive shell flags (`cp -f`, `mv -f`, `rm -f`, `rm -rf`,
  `ssh -o BatchMode=yes`).
