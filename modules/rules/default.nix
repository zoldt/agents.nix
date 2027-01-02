{ config, lib, ... }:
let
  rulesLib = import ./_defaults.nix { inherit lib; };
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
      cfg = config.agents.rules;
      mergedRules = lib.zipAttrsWith (_: builtins.concatLists) (
        (lib.optional cfg.defaults.enable rulesLib.defaultRules) ++ [ cfg.extra ]
      );
      renderedText = if cfg.enable then rulesLib.renderRules mergedRules else "";
    in
    {
      key = "agents.nix#homeModules.rules";

      options.agents.rules = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = cfg.defaults.enable || cfg.extra != { };
          defaultText = lib.literalExpression "config.agents.rules.defaults.enable || config.agents.rules.extra != { }";
          description = "Whether to enable shared global agent rules (`~/.agents/AGENTS.md` and `agents.rules.rendered`).";
        };

        defaults.enable = lib.mkEnableOption "Trent's universal cross-repo agent rules";

        extra = lib.mkOption {
          type = lib.types.attrsOf (lib.types.listOf lib.types.str);
          default = { };
          example = lib.literalExpression ''
            {
              Verification = [ "Always run nix flake check before pushing." ];
            }
          '';
          description = "Additional rule sections merged into the rendered global instructions.";
        };

        rendered = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          default = renderedText;
          description = "Rendered Markdown text of all enabled global agent rules.";
        };

        file = lib.mkOption {
          type = lib.types.nullOr lib.types.package;
          readOnly = true;
          default = if renderedText != "" then pkgs.writeText "AGENTS.md" renderedText else null;
          description = "Store derivation containing the rendered global `AGENTS.md` when non-empty.";
        };
      };

      config = lib.mkIf (cfg.enable && cfg.rendered != "") {
        home.file.".agents/AGENTS.md".text = cfg.rendered;
      };
    };

  agents.rules = {
    description = "Enable shared global agent rules";
    homeManager =
      { lib, ... }:
      {
        imports = [ config.flake.homeModules.default ];
        agents.rules = {
          enable = lib.mkDefault true;
          defaults.enable = lib.mkDefault true;
        };
      };
    provides.to-users.homeManager =
      { lib, ... }:
      {
        imports = [ config.flake.homeModules.default ];
        agents.rules = {
          enable = lib.mkDefault true;
          defaults.enable = lib.mkDefault true;
        };
      };
  };
}
