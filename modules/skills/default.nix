{
  config,
  inputs,
  lib,
  ...
}:
let
  agentLib = inputs.agent-skills.lib.agent-skills;
in
{
  flake.homeModules.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.agents.skills;

      sourceType = lib.types.submodule {
        options = {
          input = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Flake input name providing this skill source.";
          };

          path = lib.mkOption {
            type = lib.types.nullOr lib.types.path;
            default = null;
            description = "Store or directory path providing this skill source.";
          };

          subdir = lib.mkOption {
            type = lib.types.str;
            default = ".";
            description = "Subdirectory under the source containing skill directories.";
          };

          idPrefix = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Optional prefix prepended to discovered skill IDs.";
          };

          filter = {
            maxDepth = lib.mkOption {
              type = lib.types.nullOr lib.types.ints.unsigned;
              default = null;
              description = "Maximum recursion depth when discovering `SKILL.md` files.";
            };

            nameRegex = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Optional regex restricting discovered skill names.";
            };
          };
        };
      };

      skillType = lib.types.submodule (
        { name, ... }:
        {
          options = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Whether to include this explicit skill.";
            };

            from = lib.mkOption {
              type = lib.types.str;
              description = "Name of the configured source providing this skill.";
            };

            path = lib.mkOption {
              type = lib.types.str;
              default = name;
              description = "Relative path under the source's `subdir`.";
            };

            rename = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Optional new skill ID in the generated bundle.";
            };

            meta = lib.mkOption {
              type = lib.types.attrsOf lib.types.anything;
              default = { };
              description = "Optional metadata overrides for the skill.";
            };

            agents = lib.mkOption {
              type = lib.types.nullOr (lib.types.listOf lib.types.nonEmptyStr);
              default = null;
              description = "Target agent names that receive this skill (`null` installs everywhere).";
            };

            packages = lib.mkOption {
              type = lib.types.listOf lib.types.package;
              default = [ ];
              description = "Packages symlinked into the skill directory.";
            };

            rewriteCommands = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Rewrite bundled binary names in `SKILL.md` to local relative paths.";
            };

            transform = lib.mkOption {
              type = lib.types.nullOr lib.types.raw;
              default = null;
              description = "Optional function `{ original, dependencies } -> string` transforming `SKILL.md`.";
            };
          };
        }
      );

      builtBundle =
        let
          catalog = agentLib.discoverCatalog cfg.sources;
          allowlist = agentLib.allowlistFor {
            inherit catalog;
            sources = cfg.sources;
            enableAll = cfg.enableAll;
            enable = cfg.allowlist;
          };
          selection = agentLib.selectSkills {
            inherit catalog allowlist;
            sources = cfg.sources;
            skills = cfg.explicit;
          };
        in
        agentLib.mkBundle {
          inherit pkgs selection;
          name = "agents-skills-bundle";
        };
    in
    {
      key = "agents.nix#homeModules.skills";

      options.agents.skills = {
        enable = lib.mkEnableOption "shared declarative agent skills (`~/.agents/skills` and per-harness targets)";

        sources = lib.mkOption {
          type = lib.types.attrsOf sourceType;
          default = { };
          description = "Named skill catalog sources passed to `agent-skills.lib.agent-skills`.";
        };

        allowlist = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Discovered skill IDs to include in the shared bundle.";
        };

        enableAll = lib.mkOption {
          type = lib.types.either lib.types.bool (lib.types.listOf lib.types.str);
          default = false;
          description = "Enable all discovered skills across all sources (`true`) or named sources.";
        };

        explicit = lib.mkOption {
          type = lib.types.attrsOf skillType;
          default = { };
          description = "Explicit per-skill declarations, renames, packages, or target restrictions.";
        };

        bundle = lib.mkOption {
          type = lib.types.nullOr lib.types.package;
          readOnly = true;
          default = if cfg.enable then builtBundle else null;
          description = "Materialized skills bundle derivation exposing `.forTarget` when enabled.";
        };
      };

      config = lib.mkIf cfg.enable {
        # Never delegate to programs.agent-skills; materialize directly into ~/.agents/skills.
        home.file.".agents/skills" = {
          source = cfg.bundle.forTarget "agents";
          recursive = true;
          force = true;
        };
      };
    };

  agents.skills = {
    description = "Enable shared agent skills";
    homeManager =
      { lib, ... }:
      {
        imports = [ config.flake.homeModules.default ];
        agents.skills.enable = lib.mkDefault true;
      };
    provides.to-users.homeManager =
      { lib, ... }:
      {
        imports = [ config.flake.homeModules.default ];
        agents.skills.enable = lib.mkDefault true;
      };
  };
}
