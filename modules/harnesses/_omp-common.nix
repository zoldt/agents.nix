{
  # Convert agents.mcp.servers attrset into oh-my-pi's mcp.json shape.
  mkMcpConfig =
    { lib, servers }:
    let
      enabledServers = lib.filterAttrs (_: srv: srv.enable or true) servers;

      renderServer =
        _name: srv:
        let
          url = srv.url or null;
          command = srv.command or null;
          headers = srv.headers or { };
          args = srv.args or [ ];
          env = srv.env or { };
          cwd = srv.cwd or null;
          timeout = srv.timeout or null;
          transport =
            if (srv.type or null) != null then
              srv.type
            else if url != null then
              "http"
            else
              "stdio";
        in
        {
          type = transport;
        }
        // lib.optionalAttrs (transport == "stdio") (
          {
            inherit command;
          }
          // lib.optionalAttrs (args != [ ]) { inherit args; }
          // lib.optionalAttrs (env != { }) { inherit env; }
          // lib.optionalAttrs (cwd != null) { inherit cwd; }
        )
        // lib.optionalAttrs (transport != "stdio") (
          {
            inherit url;
          }
          // lib.optionalAttrs (headers != { }) { inherit headers; }
        )
        // lib.optionalAttrs (timeout != null) { inherit timeout; };
    in
    {
      "$schema" = "https://raw.githubusercontent.com/can1357/oh-my-pi/main/packages/coding-agent/src/config/mcp-schema.json";
      mcpServers = lib.mapAttrs renderServer enabledServers;
    };

  # Wrap omp with immutable config (PI_CONFIG_FILES) and optional baked
  # rules/plugin defaults while leaving $HOME/.omp/agent writable for auth/sessions.
  wrapOmp =
    {
      pkgs,
      lib,
      basePackage,
      settings ? { },
      rulesFile ? null,
      pluginDir ? null,
    }:
    let
      hasSettings = settings != { };
      configFile = (pkgs.formats.yaml { }).generate "omp-config.yml" settings;
      extraFlags =
        lib.optional (rulesFile != null) "--append-system-prompt ${lib.escapeShellArg "${rulesFile}"}"
        ++ lib.optional (pluginDir != null) "--plugin-dir ${lib.escapeShellArg "${pluginDir}"}";
      wrapperScript = pkgs.writeShellScript "omp-wrapper" ''
        set -eu
        ${lib.optionalString hasSettings ''
          PI_CONFIG_FILES="${configFile}''${PI_CONFIG_FILES:+:$PI_CONFIG_FILES}"
          export PI_CONFIG_FILES
        ''}
        case "''${1:-}" in
          --help|-h|--version|-v|help|--license|--smoke-test|__omp_worker_*)
            exec "${basePackage}/bin/omp" "$@"
            ;;
          *)
            exec "${basePackage}/bin/omp" ${lib.concatStringsSep " " extraFlags} "$@"
            ;;
        esac
      '';
    in
    if !hasSettings && extraFlags == [ ] then
      basePackage
    else
      pkgs.symlinkJoin {
        name = "${basePackage.pname or "omp"}-wrapped";
        paths = [ basePackage ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild =
          if extraFlags == [ ] then
            ''
              rm -f "$out/bin/omp"
              makeWrapper "${basePackage}/bin/omp" "$out/bin/omp" \
                --prefix PI_CONFIG_FILES : ${lib.escapeShellArg "${configFile}"}
            ''
          else
            ''
              rm -f "$out/bin/omp"
              cp "${wrapperScript}" "$out/bin/omp"
              chmod +x "$out/bin/omp"
            '';
        meta = (basePackage.meta or { }) // {
          mainProgram = "omp";
        };
      };
}
