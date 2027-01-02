# Flake-file, Den, and exported `agents` namespace bootstrap plus repo formatter.
{ inputs, ... }:
{
  imports = [
    inputs.flake-file.flakeModules.dendritic
    inputs.den.flakeModules.dendritic
    (inputs.den.namespace "agents" true)
  ];

  # Match platforms supported by upstream omp.
  systems = [
    "x86_64-linux"
    "aarch64-linux"
    "aarch64-darwin"
  ];

  flake-file = {
    description = "AI agent harnesses, tools, global rules, skills, MCP servers, and agent services";
    inputs = {
      # Standardized nixos-unstable tarball URL shared across all zoldt flakes.
      nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
      # Keep llm-agents' nixpkgs unfollowed so builds hit the numtide binary cache.
      llm-agents.url = "github:numtide/llm-agents.nix";
    };
  };

  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt-tree;
    };
}
