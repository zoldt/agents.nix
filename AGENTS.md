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
`zoldt/packages.nix`, Neovim and reusable dev shells in `zoldt/dev.nix`, host
configs in `zoldt/zen`, and secrets in `zoldt/secrets.nix`. Ignore
`zoldt/agents.nix.old` unless intentionally porting a feature into Den. Never
add `zoldt/zen` as a flake input.

## Core principles

- **One way to do each thing.** Follow these rules even when nearby code
  doesn't; update `AGENTS.md` in the same change when a rule changes. Ask
  before introducing a new recurring convention.
- **Research upstream APIs before writing code.** Inspect actual public APIs,
  top-level exports, helpers, and live docs before writing custom code,
  wrappers, or glue — do not stop at the first snippet that appears to work.
  Prefer nixpkgs packages, upstream NixOS / Home Manager options, Den
  batteries (`den.batteries.*`), and built-in library helpers over custom code.
  Do not write shell scripts or wrapper boilerplate when a pure flake output
  (`flake.*` + `nix eval --raw`) or direct runnable package (`packages.<name>`)
  already fits. When nothing upstream fits, briefly state what docs or exports
  you checked and why before writing custom code.
- **Code is the docs.** Put *why* in comments beside the code; keep
  `README.md` as an export/layout/command map and `AGENTS.md` for rules.
- **Names and formatting.** Use kebab-case for files, modules, aspects, and
  options. Format with `nix fmt` (`pkgs.nixfmt-tree`, official RFC 166
  `nixfmt` with `[ whitespace ]` and `{ whitespace }`). `flake-file.formatter`
  uses its built-in default `pkgs: pkgs.nixfmt` — do not override it.
- **Scope and verification.** Treat docs-only requests as docs-only, keep
  rules with the component that owns them, and verify the requested outcome on
  the affected target before calling it fixed (reporting separately what was
  edited, checked, and activated).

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
- **Global rules (`agents.rules`)**: Single source of truth for Trent's
  universal cross-repo general rules (Context, Scope, Verification, Git
  handoff, Issue tracking, Upstream-first API research, One way to do each
  thing, Code is the docs, non-interactive shell flags), baked into wrapped
  agents so they do not need to be synced across repos.
- **Denful module requirements**:
  - **Do NOT reuse Home Manager's `programs.*`** (`programs.mcp`,
    `programs.claude-code`, `programs.codex`, etc.) for MCP, skills, rules, or
    harnesses. Expose everything through the `agents` Den namespace
    (`flake.denful.agents`) and standalone wrapped packages.
  - No `homeManagerModules.default` or `.enable = true` booleans — inclusion in
    `includes` activates a harness (`[ agents.omp ]`, later
    `[ agents.claude-code ]`), and namespace merging in `zen` extends
    `agents.<harness>` or `agents.{rules,skills,mcp}` directly.
  - Always include a `description` string on any custom `den.classes.<name>`
    or `agents.classes.<name>` declaration (required by Den's
    `classSchemaType`).
  - Use direct nesting for new sub-aspects (`agents.<group>.<child>`),
    reserving `provides` for cross-entity routing (`provides.to-users.homeManager`).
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
- **Auto-discovery (`import-tree`) & layout**: Every `.nix` file under
  `modules/` is imported automatically; prefix helper files or directories
  imported explicitly with `_` so `import-tree` skips them. Keep flake/Den
  wiring flat in `modules/` and put implementation details (including
  `dev-shells/`, never installed system-wide) in domain directories.
- **Dev shell convention**: `modules/dev-shells/nix.nix` exposes
  `devShells.<system>.nix` (aliased to `devShells.<system>.default`) and
  inherits from [zoldt/dev.nix](https://github.com/zoldt/dev.nix)
  (`inputsFrom = [ inputs.dev.devShells.${system}.nix ]` or includes
  `inputs'.dev.packages.default`) so Trent's `nvf` Neovim, `nixd`, `nixfmt`,
  and `nixfmt-tree` are always available in the shell.
- **Flake output placement**: Use `flake.*` (no `perSystem`) for pure
  system-independent outputs; use `perSystem` for repo utilities
  (`devShells.*`, `formatter = pkgs.nixfmt-tree`, standalone runnable
  `packages.<name>`). Expose runnable scripts/CLIs directly as
  `packages.<name>` rather than adding redundant `apps.<name>` wrappers.
- **Den & NixOS gotchas**:
  - Keep `imports = [ ... ];` at the top level of a NixOS / Home Manager
    module, never inside `lib.mkMerge`.
  - Use `agents.schema.conf` / `den.schema.conf` for single-valued scalar
    options; reserve `den.attributes` for multi-producer pools (readers
    always receive a list).
  - Deliver Home Manager config at top-level `homeManager` for aspects included
    on a user or standalone home, and via `provides.to-users.homeManager` for
    aspects included on a host targeting its hosted users.
  - Never write defensive `lib.optional` existence-check shims for sibling
    exports; rely on `{ }` stubs and real contracts.
  - Never evaluate an unset `sops` option like
    `config.sops.defaultSopsFile != null`; gate service-side `sops.secrets` on
    `options ? sops` (or `options.sops.defaultSopsFile.isDefined`) in a
    separate module from `imports`.
- **Keep `numtide/llm-agents.nix`'s `nixpkgs` unfollowed** (no
  `inputs.nixpkgs.follows`) so builds hit the numtide binary cache.
- **MCP servers**: Declare shared MCP servers once under `agents.mcp` and wire
  them into each harness. Read tokens from environment variables
  (`Bearer ${VAR}`), never hardcoded.
- **Secrets**: Declare service-specific `sops.secrets.<name>` beside the agent
  NixOS service that reads them (never in `zen`), safely gated on `options ? sops`.
- **Standard `nixpkgs` URL & declarative `flake.nix`**: Set
  `flake-file.inputs.nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";`
  (leaving `llm-agents.nix` unfollowed). Edit `flake-file.inputs` and run
  `nix run .#write-flake`; never hand-edit `flake.nix`.

```text
modules/
  dendritic.nix   # flake-file + den + agents namespace bootstrap, nixfmt-tree formatter
  defaults.nix    # shared defaults, agents.schema.conf, and { } stubs
  dev-shells/     # repo devShells (nix.nix: inherits zoldt/dev.nix)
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
- Run `nix fmt` and `nix flake check` (including `check-flake-file`) before
  pushing.
- Call reusable CI workflows from [zoldt/.github](https://github.com/zoldt/.github)
  pinned by commit SHA instead of duplicating workflow YAML.
- Land changes on `main` via pull requests on topic branches.
- Use non-interactive shell flags (`cp -f`, `mv -f`, `rm -f`, `rm -rf`,
  `ssh -o BatchMode=yes`).
