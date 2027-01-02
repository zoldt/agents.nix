{ inputs, ... }:
{
  imports = [
    inputs.flake-file.flakeModules.dendritic
    inputs.den.flakeModules.dendritic
    inputs.home-manager.flakeModules.home-manager
    (inputs.den.namespace "agents" true)
  ];

  systems = [
    "x86_64-linux"
    "aarch64-linux"
    "aarch64-darwin"
  ];

  flake-file = {
    description = "Trent's AI agent harnesses, global rules, skills, MCP servers, and agent services";

    inputs = {
      nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
      nixpkgs-lib.follows = "nixpkgs";
      flake-parts = {
        url = "github:hercules-ci/flake-parts";
        inputs.nixpkgs-lib.follows = "nixpkgs-lib";
      };
      flake-file.url = "github:denful/flake-file";
      import-tree.url = "github:denful/import-tree";
      den.url = "github:denful/den";
      home-manager = {
        url = "github:nix-community/home-manager";
        inputs.nixpkgs.follows = "nixpkgs";
      };
      # Leave llm-agents' nixpkgs unfollowed so packages hit the numtide binary cache.
      llm-agents.url = "github:numtide/llm-agents.nix";
      agent-skills = {
        url = "github:kyure-a/agent-skills-nix";
        inputs.nixpkgs.follows = "nixpkgs";
      };
      paseo = {
        url = "github:getpaseo/paseo";
        inputs.nixpkgs.follows = "nixpkgs";
      };
      dev = {
        url = "github:zoldt/dev.nix";
        inputs.nixpkgs.follows = "nixpkgs";
      };
    };
  };

  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt-tree;
    };
}
