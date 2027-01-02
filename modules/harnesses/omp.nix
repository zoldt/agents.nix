# oh-my-pi (omp) harness module (homeModules.default), thin Den aspect, and standalone package.
{ config, inputs, ... }:
{
  flake.homeModules.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.agents.omp;
      skillsCfg = config.agents.skills;
      mcpCfg = config.agents.mcp;

      # When agents.skills uses per-agent target filtering, disable shared ~/.agents/skills
      # discovery for omp and supply only the omp-filtered bundle directory via config overlay.
      hasRestrictedSkills =
        skillsCfg.enable && skillsCfg.bundle != null && (skillsCfg.bundle.hasTargetRestrictions or false);

      skillsOverlay = lib.optionalAttrs hasRestrictedSkills {
        skills =
          (lib.optionalAttrs (!(cfg.settings.skills or { } ? enableAgentsUser)) {
            enableAgentsUser = false;
          })
          // {
            customDirectories = [
              "${skillsCfg.bundle.forTarget "omp"}"
            ]
            ++ (cfg.settings.skills.customDirectories or [ ]);
          };
      };

      effectiveSettings = lib.recursiveUpdate cfg.settings skillsOverlay;

      wrappedOmp = import ./_omp-wrap.nix {
        inherit pkgs lib;
        ompPackage = cfg.package;
        settings = effectiveSettings;
        # agents.rules already writes ~/.agents/AGENTS.md, which omp discovers natively.
        mcpServers = if mcpCfg.enable then mcpCfg.servers else { };
      };
    in
    {
      key = "agents.nix#homeModules.default.omp";

      options.agents.omp = {
        enable = lib.mkEnableOption "oh-my-pi (omp) coding agent harness";

        package = lib.mkOption {
          type = lib.types.package;
          default = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.omp;
          defaultText = lib.literalExpression "inputs.llm-agents.packages.\${pkgs.stdenv.hostPlatform.system}.omp";
          description = "Base omp package wrapped with configured agents.* settings.";
        };

        settings = lib.mkOption {
          type = (pkgs.formats.yaml { }).type;
          default = { };
          description = "Harness-specific omp settings applied as a YAML --config overlay.";
        };
      };

      config = lib.mkIf cfg.enable {
        home.packages = [ wrappedOmp ];
      };
    };

  # Thin Den wrapper; intentionally decoupled from agents.{rules,skills,mcp}.
  agents.omp = {
    description = "Enable the oh-my-pi (omp) coding agent harness.";
    homeManager = {
      imports = [ config.flake.homeModules.default ];
      agents.omp.enable = true;
    };
  };

  perSystem =
    {
      lib,
      pkgs,
      system,
      ...
    }:
    let
      rulesLib = import ../rules/_default-rules.nix { inherit lib; };
      mcpLib = import ../mcp/_render.nix { inherit lib; };
    in
    {
      packages.omp = import ./_omp-wrap.nix {
        inherit pkgs lib;
        ompPackage = inputs.llm-agents.packages.${system}.omp;
        settings = {
          startup.quiet = true;
        };
        rulesText = rulesLib.renderMarkdown rulesLib.defaultRules;
        mcpServers = mcpLib.defaultStandaloneServers;
        createEmptySkillsDir = true;
      };
    };
}
