# DO-NOT-EDIT. This file was auto-generated using github:denful/flake-file.
# Use `nix run .#write-flake` to regenerate.
{
  description = "Trent's AI agent harnesses, global rules, skills, MCP servers, and agent services";

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);

  inputs = {
    agent-skills = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:kyure-a/agent-skills-nix";
    };
    den.url = "github:denful/den";
    dev = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:zoldt/dev.nix";
    };
    flake-file.url = "github:denful/flake-file";
    flake-parts = {
      inputs.nixpkgs-lib.follows = "nixpkgs-lib";
      url = "github:hercules-ci/flake-parts";
    };
    home-manager = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:nix-community/home-manager";
    };
    import-tree.url = "github:denful/import-tree";
    llm-agents.url = "github:numtide/llm-agents.nix";
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    nixpkgs-lib.follows = "nixpkgs";
    paseo = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:getpaseo/paseo";
    };
  };
}
