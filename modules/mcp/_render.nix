# Shared MCP server serialization helpers and default standalone servers.
{ lib }:
{
  # Keyless HTTPS defaults baked into standalone runnable agents.
  defaultStandaloneServers = {
    context7.url = "https://mcp.context7.com/mcp";
    deepwiki.url = "https://mcp.deepwiki.com/mcp";
  };

  renderMcpConfig =
    servers:
    let
      renderServer =
        _name: server:
        let
          transport =
            if (server.type or null) != null then
              server.type
            else if (server.url or null) != null then
              "http"
            else
              "stdio";
        in
        {
          type = transport;
        }
        // lib.optionalAttrs ((server.url or null) != null) { inherit (server) url; }
        // lib.optionalAttrs ((server.headers or { }) != { }) { inherit (server) headers; }
        // lib.optionalAttrs ((server.command or null) != null) { inherit (server) command; }
        // lib.optionalAttrs ((server.args or [ ]) != [ ]) { inherit (server) args; }
        // lib.optionalAttrs ((server.env or { }) != { }) { inherit (server) env; }
        // lib.optionalAttrs ((server.cwd or null) != null) { inherit (server) cwd; }
        // lib.optionalAttrs ((server.timeout or null) != null) { inherit (server) timeout; }
        // lib.optionalAttrs (!(server.enabled or true)) { enabled = false; };
    in
    {
      mcpServers = lib.mapAttrs renderServer servers;
    };
}
