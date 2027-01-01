{ lib, ... }:
{
  # Match platforms supported by upstream llm-agents.nix `omp` so `nix flake check`
  # only evaluates systems where the harness binary can be built.
  den.systems = lib.mkDefault [
    "x86_64-linux"
    "aarch64-linux"
    "aarch64-darwin"
  ];

  # Export `{ }` stubs for planned `agents` namespace members so `zoldt/zen`
  # can wire them immediately without defensive existence shims.
  agents = {
    rules = { };
    skills = { };
    mcp = { };
    schema.conf = { };
  };

  # Placeholder overlay until custom AI tool packages are added under `modules/packages/`.
  flake.overlays.default = lib.mkDefault (_final: _prev: { });
}
