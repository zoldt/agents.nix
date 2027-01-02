# Declarative agent skills built via agent-skills.lib.agent-skills (never programs.agent-skills).
{ config, inputs, ... }:
{
  flake-file.inputs.agent-skills-nix = {
    url = "github:Kyure-A/agent-skills-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.homeModules.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.agents.skills;
      agentLib = inputs.agent-skills-nix.lib.agent-skills;
      catalog = agentLib.discoverCatalog cfg.sources;
      selection = agentLib.selectSkills {
        inherit catalog;
        inherit (cfg) sources allowlist;
        skills = cfg.explicit;
      };
      bundle = agentLib.mkBundle {
        inherit pkgs selection;
      };
    in
    {
      key = "agents.nix#homeModules.default.skills";

      options.agents.skills = {
        enable = lib.mkEnableOption "declarative agent skills via agent-skills-nix";

        sources = lib.mkOption {
          type = lib.types.attrsOf lib.types.anything;
          default = { };
          description = "Skill source definitions passed to agent-skills.lib.agent-skills.discoverCatalog (use `path = <flake-input>;`).";
        };

        allowlist = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Skill IDs to enable from discovered sources.";
        };

        explicit = lib.mkOption {
          type = lib.types.attrsOf lib.types.anything;
          default = { };
          description = "Per-skill path/target overrides passed as `skills` to agent-skills.lib.agent-skills.selectSkills.";
        };

        bundle = lib.mkOption {
          type = lib.types.nullOr lib.types.package;
          readOnly = true;
          default = if cfg.enable then bundle else null;
          description = "Materialized agent-skills bundle derivation (with .forTarget) when enabled.";
        };
      };

      config = lib.mkIf cfg.enable {
        home.file.".agents/skills" = {
          source = bundle;
          recursive = true;
          force = true;
        };
      };
    };

  agents.skills = {
    description = "Enable declarative agent skills via agent-skills-nix.";
    homeManager = {
      imports = [ config.flake.homeModules.default ];
      agents.skills.enable = true;
    };
  };
}
