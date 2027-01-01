{
  inputs,
  lib,
  ...
}:
{
  imports = [
    (inputs.flake-file.flakeModules.dendritic or { })
    (inputs.den.flakeModules.dendritic or { })
    # Expose the `agents` namespace as `flake.denful.agents.*` for zoldt/zen.
    (inputs.den.namespace "agents" true)
  ];

  flake-file = {
    description = "AI agent harnesses, tools, rules, skills, MCP servers, and services";
    inputs = {
      nixpkgs.url = lib.mkDefault "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
      nixpkgs-lib.follows = lib.mkDefault "nixpkgs";
      den.url = lib.mkDefault "github:denful/den";
      flake-file.url = lib.mkDefault "github:denful/flake-file";
      flake-parts = {
        url = lib.mkDefault "github:hercules-ci/flake-parts";
        inputs.nixpkgs-lib.follows = lib.mkDefault "nixpkgs-lib";
      };
      import-tree.url = lib.mkDefault "github:denful/import-tree";
      agent-skills = {
        url = lib.mkDefault "github:Kyure-A/agent-skills-nix";
        inputs.nixpkgs.follows = lib.mkDefault "nixpkgs";
      };
    };
  };

  perSystem = { pkgs, ... }: {
    formatter = pkgs.alejandra;
  };
}
