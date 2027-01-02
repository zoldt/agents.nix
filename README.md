# agents.nix

Greenfield [Den](https://github.com/denful/den) flake owning Trent's AI agent
harnesses, AI tools, global agent rules and skills, shared MCP server
definitions, standalone runnable agent packages
(`nix run github:zoldt/agents.nix#<agent>`), and server-side agent services.
Consumed as a flake input by [zoldt/zen](https://github.com/zoldt/zen). See
[AGENTS.md](AGENTS.md) for repository rules, Denful module requirements, and
verification workflow.

> This repository is currently a docs-first scaffold. The next step is
> initializing the Den flake (`flake-parts`, `flake-file`, `import-tree`,
> `llm-agents.nix`, `agent-skills-nix`), stubbing planned exports as `{ }`,
> and wiring up `omp` (`agents.omp` + `packages.<system>.omp`) first.

## Exports

| Export | Kind | Initial stub | Purpose |
| --- | --- | --- | --- |
| `homeModules.default` | Home Manager module | `{ }` | Standard module (single source of truth) declaring top-level `agents.*` (`rules`, `skills`, `mcp`, `omp`, future `claude-code`/`codex`, etc.) with zero side effects on Home Manager `programs.*` |
| `nixosModules.default` | NixOS module | `{ }` | Standard module (single source of truth) declaring server-side agent services (`agents.paseo`, etc.) with backend-agnostic secret inputs (`{ file; env; command; }` — no `sops-nix` coupling) |
| `nixosModules.overlay` | NixOS module | `{ }` | Standard module applying `overlays.default` to `nixpkgs.overlays` |
| `denful.agents.base` | Den aspect | `{ }` | Thin wrapper importing `homeModules.default` / `nixosModules.default` so Den consumers get the `agents.*` option schema without duplicating logic |
| `denful.agents.overlay` | Den aspect | `{ }` | Thin wrapper importing `nixosModules.overlay` on `nixos` hosts in `zen` |
| `denful.agents.omp` | Den aspect | `{ }` | Thin wrapper importing `homeModules.default` and setting `agents.omp.enable = true` (does **not** pull `rules`/`skills`/`mcp` as hidden side-effect `includes`) |
| `denful.agents.rules` | Den aspect | `{ }` | Thin wrapper importing `homeModules.default` and setting `agents.rules.enable = true` (extensible in `zen`) |
| `denful.agents.skills` | Den aspect | `{ }` | Thin wrapper importing `homeModules.default` and setting `agents.skills.enable = true` |
| `denful.agents.mcp` | Den aspect | `{ }` | Thin wrapper importing `homeModules.default` and setting `agents.mcp.enable = true` |
| `denful.agents.paseo` | Den aspect | `{ }` | Thin wrapper importing `nixosModules.default` and setting `agents.paseo.enable = true` |
| `denful.agents.schema.conf` | Den schema module | `{ }` | Optional typed per-user/home harness tunables imported into `den.schema.conf` |
| `packages.<system>.omp` | Standalone package | *(placeholder)* | `nix run github:zoldt/agents.nix#omp` (default rules and MCP servers baked in, with an empty default skills dir until default skill source inputs are added; mutable auth/session state in `$HOME`) |
| `overlays.default` | nixpkgs overlay | `_final: _prev: { }` | Exposes custom AI tool packages on `pkgs` |
| `devShells.<system>.nix` (aliased to `devShells.<system>.default`) | Dev shell | *(from `zoldt/dev.nix`)* | Inherits `inputs.dev.devShells.${system}.nix` (`nvim`, `nixd`, `nixfmt`, `nixfmt-tree`) |
| `formatter.<system>` | Formatter | `pkgs.nixfmt-tree` | Official RFC 166 `nixfmt` via `nixfmt-tree` |

## Interface (`agents.*`)

`homeModules.default` and `nixosModules.default` declare a clean `agents.*`
namespace independent of Home Manager's `programs.*` options:

```nix
# homeModules.default — zero side effects on programs.{claude-code,codex,mcp,agent-skills,...}
agents = {
  rules = {
    enable = true;
    defaults.enable = true;        # Trent's universal cross-repo rules
    extra = { ... };               # merged across modules/aspects; consumed by every enabled harness
  };

  skills = {
    enable = true;
    # Built via agent-skills.lib.agent-skills (never imports programs.agent-skills)
    sources = { ... };             # pass `path = <flake-input>;` (lib.agent-skills binds its own inputs)
    allowlist = [ "..." ];         # skill IDs to enable from discovered sources
    explicit = { ... };            # per-skill path/target overrides
  };

  mcp = {
    enable = true;
    servers.<name> = {             # shared across every enabled harness (never touches programs.mcp)
      url = "...";                 # or command + args
      headers = {
        Authorization = "Bearer \${API_TOKEN}"; # env-var ref or secret-source wiring, never hardcoded
      };
    };
  };

  omp = {
    enable = true;                 # reads config.agents.{rules,skills,mcp}; mutable state stays in $HOME
    package = ...;                 # defaults to wrapped omp from numtide/llm-agents.nix
    settings = { ... };            # harness-specific config and extras
  };
  # future harnesses (agents.claude-code, agents.codex, ...) follow the exact same shape
};

# nixosModules.default — server-side agent services (backend-agnostic secrets, no sops-nix coupling)
agents.paseo = {
  enable = true;
  apiToken.file = "...";           # typed secret-source submodule: { file; env; command; } (mutually exclusive)
};
```

Enabling `agents.omp` consumes whatever is configured in
`config.agents.{rules,skills,mcp}` without forcing those options on globally;
enabling `agents.rules`, `agents.skills`, or `agents.mcp` configures shared
agent state independently of which harness is enabled.

### Usage

Standard Home Manager / NixOS:

```nix
imports = [
  inputs.agents.homeModules.default
  # or inputs.agents.nixosModules.default on NixOS hosts
];
agents.rules.enable = true;
agents.skills = {
  enable = true;
  allowlist = [ "..." ];
};
agents.mcp = {
  enable = true;
  servers.context7.url = "https://mcp.context7.com/mcp";
};
agents.omp.enable = true;
```

Denful in `zoldt/zen`:

```nix
imports = [ (inputs.den.namespace "agents" [ inputs.agents ]) ];
den.schema.conf.imports = [ agents.schema.conf ];
den.schema.host.includes = [ agents.overlay ];
den.aspects.trent.includes = [
  agents.rules
  agents.skills
  agents.mcp
  agents.omp # future: agents.claude-code, etc.
];
# Or customize options directly in any aspect's homeManager / nixos module:
den.aspects.my-host.nixos = { config, ... }: {
  imports = [ inputs.agents.nixosModules.default ];
  agents.paseo = {
    enable = true;
    apiToken.file = config.secrets.entries.paseo-api-token.path;
  };
};
```

Running standalone anywhere:

```sh
nix run github:zoldt/agents.nix#omp
```

## Planned layout and commands

| Path | Holds |
| --- | --- |
| `flake.nix` | Auto-generated by `flake-file` (do not hand-edit) |
| `modules/dendritic.nix` | `flake-file`, `den`, and `agents` namespace bootstrap + `nixfmt-tree` formatter |
| `modules/defaults.nix` | Shared defaults, `agents.schema.conf`, and `{ }` stubs |
| `modules/dev-shells/nix.nix` | Repo `devShells.nix` / `default` inheriting from `zoldt/dev.nix` |
| `modules/{rules,skills,mcp,harnesses,packages,services}/` | Option/implementation modules (`homeModules.default` / `nixosModules.default`) + thin `denful.agents.*` wrappers (auto-imported by `import-tree`) |
| `.mcp.json` | Project MCP servers (`context7`, `deepwiki`) |
| `AGENTS.md` | Rules, Denful contract, and verification workflow |
| `CLAUDE.md` | Bridge to `AGENTS.md` (`@AGENTS.md`) |

Planned flake commands (available once initialized):

```sh
nix develop                          # enter devShells.nix (nvim, nixd, nixfmt, nixfmt-tree)
nix run github:zoldt/agents.nix#omp  # run the wrapped omp agent anywhere
nix run .#write-flake                # regenerate flake.nix from flake-file.inputs
nix fmt                              # format Nix files with nixfmt-tree (RFC 166)
nix flake check                      # validate flake, check-flake-file, and packages
```
