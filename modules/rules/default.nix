# Shared global agent rules option module (homeModules.default) and thin Den aspect.
{ config, ... }:
{
  flake.homeModules.default =
    { config, lib, ... }:
    let
      cfg = config.agents.rules;
      rulesLib = import ./_default-rules.nix { inherit lib; };
      sources = lib.optional cfg.defaults.enable rulesLib.defaultRules ++ [ cfg.extra ];
      merged = lib.filterAttrs (_: items: items != [ ]) (lib.zipAttrsWith (_: lib.flatten) sources);
      rendered = if cfg.enable then rulesLib.renderMarkdown merged else "";
    in
    {
      key = "agents.nix#homeModules.default.rules";

      options.agents.rules = {
        enable = lib.mkEnableOption "shared global agent rules";

        defaults.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Include Trent's universal cross-repo agent rules.";
        };

        extra = lib.mkOption {
          type = lib.types.attrsOf (lib.types.listOf lib.types.str);
          default = { };
          description = "Additional rule sections merged across modules/aspects and consumed by enabled harnesses.";
        };

        sections = lib.mkOption {
          type = lib.types.attrsOf (lib.types.listOf lib.types.str);
          readOnly = true;
          default = if cfg.enable then merged else { };
          description = "Resolved non-empty rule sections when agents.rules.enable is true.";
        };

        rendered = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          default = rendered;
          description = "Rendered Markdown global rules consumed by enabled harnesses.";
        };
      };

      config = lib.mkIf (cfg.enable && rendered != "") {
        # Shared user instructions location read natively by omp, pi, and other compatible harnesses.
        home.file.".agents/AGENTS.md".text = rendered;
      };
    };

  agents.rules = {
    description = "Enable shared global agent rules.";
    homeManager = {
      imports = [ config.flake.homeModules.default ];
      agents.rules.enable = true;
    };
  };
}
