# Shared MCP server definitions (homeModules.default) and thin Den aspect.
{ config, ... }:
{
  flake.homeModules.default =
    { config, lib, ... }:
    let
      cfg = config.agents.mcp;
      serverSubmodule = lib.types.submodule {
        options = {
          enabled = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Whether this MCP server is enabled.";
          };

          type = lib.mkOption {
            type = lib.types.nullOr (
              lib.types.enum [
                "http"
                "sse"
                "stdio"
              ]
            );
            default = null;
            description = "Explicit MCP transport; inferred from url or command when null.";
          };

          url = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Remote MCP server URL (http/sse transport).";
          };

          headers = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            description = "HTTP headers sent to remote MCP servers (use `Bearer \${VAR}` for tokens).";
          };

          command = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Executable command for stdio MCP servers.";
          };

          args = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Arguments passed to stdio MCP commands.";
          };

          env = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            description = "Environment variables passed to stdio MCP commands.";
          };

          cwd = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Optional working directory for stdio MCP commands.";
          };

          timeout = lib.mkOption {
            type = lib.types.nullOr lib.types.int;
            default = null;
            description = "Optional request timeout in milliseconds.";
          };
        };
      };
    in
    {
      key = "agents.nix#homeModules.default.mcp";

      options.agents.mcp = {
        enable = lib.mkEnableOption "shared MCP server definitions";

        servers = lib.mkOption {
          type = lib.types.attrsOf serverSubmodule;
          default = { };
          description = "Shared MCP server definitions consumed by enabled harnesses.";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = lib.mapAttrsToList (name: server: {
          assertion = (server.url != null) != (server.command != null);
          message = "agents.mcp.servers.${name}: specify exactly one of `url` or `command`.";
        }) cfg.servers;
      };
    };

  agents.mcp = {
    description = "Enable shared MCP server definitions.";
    homeManager = {
      imports = [ config.flake.homeModules.default ];
      agents.mcp.enable = true;
    };
  };
}
