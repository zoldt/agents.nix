{
  config,
  inputs,
  lib,
  ...
}:
let
  ompCommon = import ./_omp-common.nix;
  rulesLib = import ../rules/_defaults.nix { inherit lib; };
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
      cfg = config.agents.omp;
      system = pkgs.stdenv.hostPlatform.system;

      skillsDirs =
        (cfg.settings.skills.customDirectories or [ ])
        ++ lib.optional (
          config.agents.skills.enable && config.agents.skills.bundle != null
        ) "${config.agents.skills.bundle.forTarget "omp"}";

      effectiveSettings =
        cfg.settings
        // lib.optionalAttrs (skillsDirs != [ ]) {
          skills = (cfg.settings.skills or { }) // {
            customDirectories = skillsDirs;
          };
        };

      enabledMcpServers =
        if config.agents.mcp.enable then
          lib.filterAttrs (_: srv: srv.enable) config.agents.mcp.servers
        else
          { };

      wrappedOmp = ompCommon.wrapOmp {
        inherit pkgs lib;
        basePackage = cfg.package;
        settings = effectiveSettings;
      };
    in
    {
      key = "agents.nix#homeModules.omp";

      options.agents.omp = {
        enable = lib.mkEnableOption "oh-my-pi (`omp`) coding agent harness";

        package = lib.mkOption {
          type = lib.types.package;
          default = inputs.llm-agents.packages.${system}.omp;
          defaultText = lib.literalExpression "inputs.llm-agents.packages.\${pkgs.stdenv.hostPlatform.system}.omp";
          description = "Base `omp` package (defaults to `numtide/llm-agents.nix` for binary cache hits).";
        };

        settings = lib.mkOption {
          type = (pkgs.formats.yaml { }).type;
          default = { };
          description = "Immutable `omp` settings layered via `PI_CONFIG_FILES` while keeping `$HOME/.omp/agent` writable.";
        };
      };

      config = lib.mkIf cfg.enable {
        home.packages = [ wrappedOmp ];

        # Write shared MCP server definitions into omp's native user config without touching programs.mcp.
        home.file.".omp/agent/mcp.json" = lib.mkIf (enabledMcpServers != { }) {
          text = builtins.toJSON (
            ompCommon.mkMcpConfig {
              inherit lib;
              servers = enabledMcpServers;
            }
          );
        };
      };
    };

  # Thin Den aspect: never pulls rules/skills/mcp as hidden side-effect includes.
  agents.omp = {
    description = "Enable oh-my-pi (omp) coding agent harness";
    homeManager =
      { lib, ... }:
      {
        imports = [ config.flake.homeModules.default ];
        agents.omp.enable = lib.mkDefault true;
      };
    provides.to-users.homeManager =
      { lib, ... }:
      {
        imports = [ config.flake.homeModules.default ];
        agents.omp.enable = lib.mkDefault true;
      };
  };

  perSystem =
    {
      pkgs,
      system,
      ...
    }:
    let
      defaultRulesFile = pkgs.writeText "AGENTS.md" (rulesLib.renderRules rulesLib.defaultRules);

      defaultMcpJson = (pkgs.formats.json { }).generate "omp-default-mcp.json" (
        ompCommon.mkMcpConfig {
          inherit lib;
          servers = {
            context7.url = "https://mcp.context7.com/mcp";
            deepwiki.url = "https://mcp.deepwiki.com/mcp";
          };
        }
      );

      defaultPluginJson = (pkgs.formats.json { }).generate "omp-default-plugin.json" {
        name = "zoldt-agents-defaults";
        version = "0.1.0";
        description = "Default MCP servers and skills baked into standalone omp";
      };

      defaultPluginDir = pkgs.runCommandLocal "omp-default-plugin" { } ''
        mkdir -p "$out/.omp-plugin" "$out/skills"
        cp "${defaultPluginJson}" "$out/.omp-plugin/plugin.json"
        cp "${defaultMcpJson}" "$out/.mcp.json"
      '';
    in
    {
      packages.omp = ompCommon.wrapOmp {
        inherit pkgs lib;
        basePackage = inputs.llm-agents.packages.${system}.omp;
        rulesFile = defaultRulesFile;
        pluginDir = defaultPluginDir;
      };
    };
}
