{ config, lib, ... }:
{
  flake.homeModules.default =
    { config, lib, ... }:
    let
      cfg = config.agents.mcp;

      serverType = lib.types.submodule {
        options = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Whether this MCP server entry is active for enabled harnesses.";
          };

          type = lib.mkOption {
            type = lib.types.nullOr (
              lib.types.enum [
                "stdio"
                "http"
                "sse"
              ]
            );
            default = null;
            description = "Explicit MCP transport; inferred from `url` (`http`) or `command` (`stdio`) when null.";
          };

          url = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Endpoint URL for `http` or `sse` MCP servers.";
          };

          headers = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            example = lib.literalExpression ''
              {
                Authorization = "Bearer \''${API_TOKEN}";
              }
            '';
            description = "HTTP headers sent to remote MCP servers (use env-var refs, never hardcoded secrets).";
          };

          command = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Executable command for `stdio` MCP servers.";
          };

          args = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Arguments passed to `command` for `stdio` MCP servers.";
          };

          env = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            description = "Environment variables passed to `stdio` MCP servers.";
          };

          cwd = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Optional working directory for `stdio` MCP servers.";
          };

          timeout = lib.mkOption {
            type = lib.types.nullOr lib.types.ints.unsigned;
            default = null;
            description = "Optional request timeout in milliseconds (`0` disables client-side timeouts).";
          };
        };
      };

      enabledServers = lib.filterAttrs (_: srv: srv.enable) cfg.servers;
    in
    {
      key = "agents.nix#homeModules.mcp";

      options.agents.mcp = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = cfg.servers != { };
          defaultText = lib.literalExpression "config.agents.mcp.servers != { }";
          description = "Whether shared MCP server definitions are exposed to enabled harnesses.";
        };

        servers = lib.mkOption {
          type = lib.types.attrsOf serverType;
          default = { };
          description = "Shared MCP server definitions consumed by each enabled harness (never touches `programs.mcp`).";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = lib.mapAttrsToList (name: srv: {
          assertion = (srv.url != null) != (srv.command != null);
          message = "agents.mcp.servers.${name} must specify exactly one of `url` or `command`.";
        }) enabledServers;
      };
    };

  agents.mcp = {
    description = "Enable shared MCP server definitions";
    homeManager =
      { lib, ... }:
      {
        imports = [ config.flake.homeModules.default ];
        agents.mcp.enable = lib.mkDefault true;
      };
    provides.to-users.homeManager =
      { lib, ... }:
      {
        imports = [ config.flake.homeModules.default ];
        agents.mcp.enable = lib.mkDefault true;
      };
  };
}
