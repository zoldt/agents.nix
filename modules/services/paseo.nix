{
  config,
  inputs,
  ...
}:
{
  flake.nixosModules.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.agents.paseo;
      system = pkgs.stdenv.hostPlatform.system;

      secretFile = if cfg.apiTokenFile != null then cfg.apiTokenFile else cfg.apiToken.file;
      secretSourcesCount =
        (lib.optional (cfg.apiTokenFile != null) 1)
        ++ (lib.optional (cfg.apiToken.file != null) 1)
        ++ (lib.optional (cfg.apiToken.env != null) 1)
        ++ (lib.optional (cfg.apiToken.command != null) 1);
      hasSecretSource = secretSourcesCount != [ ];

      paseoServerCmd =
        "${cfg.package}/bin/paseo-server"
        + lib.optionalString (!cfg.relay.enable) " --no-relay";

      wrappedServer = pkgs.writeShellScript "paseo-server-wrapped" (
        lib.optionalString (secretFile != null) ''
          PASEO_PASSWORD="$(tr -d '\r\n' < "$CREDENTIALS_DIRECTORY/paseo-api-token")"
          export PASEO_PASSWORD
        ''
        + lib.optionalString (cfg.apiToken.env != null) ''
          eval "PASEO_PASSWORD=\"\''${${cfg.apiToken.env}:-}\""
          export PASEO_PASSWORD
        ''
        + lib.optionalString (cfg.apiToken.command != null) ''
          PASEO_PASSWORD="$(${cfg.apiToken.command})"
          export PASEO_PASSWORD
        ''
        + ''
          exec ${paseoServerCmd} "$@"
        ''
      );
    in
    {
      key = "agents.nix#nixosModules.paseo";

      imports = [ inputs.paseo.nixosModules.default ];

      options.agents.paseo = {
        enable = lib.mkEnableOption "Paseo server-side agent daemon";

        package = lib.mkOption {
          type = lib.types.package;
          default = inputs.paseo.packages.${system}.default;
          defaultText = lib.literalExpression "inputs.paseo.packages.\${pkgs.stdenv.hostPlatform.system}.default";
          description = "Paseo package used for the NixOS daemon and CLI.";
        };

        user = lib.mkOption {
          type = lib.types.str;
          default = "paseo";
          description = "User account under which Paseo runs.";
        };

        group = lib.mkOption {
          type = lib.types.str;
          default = "paseo";
          description = "Group under which Paseo runs.";
        };

        dataDir = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional directory override for Paseo state (`PASEO_HOME`).";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 6767;
          description = "Port for the Paseo daemon to listen on.";
        };

        listenAddress = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1";
          description = "Bind address for the Paseo daemon.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether to open the firewall for `agents.paseo.port`.";
        };

        hostnames = lib.mkOption {
          type = lib.types.either (lib.types.enum [ true ]) (lib.types.listOf lib.types.str);
          default = [ ];
          description = "Allowed Host header patterns for DNS rebinding protection.";
        };

        relay = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Whether to enable relay-based remote access.";
          };

          mode = lib.mkOption {
            type = lib.types.enum [
              "hosted"
              "remote"
            ];
            default = "hosted";
            description = "Relay mode (`hosted` or self-hosted `remote`).";
          };

          host = lib.mkOption {
            type = lib.types.str;
            default = "";
            description = "Relay hostname when `relay.mode = \"remote\"`.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 443;
            description = "Relay port when `relay.mode = \"remote\"`.";
          };

          useTls = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Whether to connect to the relay over TLS.";
          };

          publicUseTls = lib.mkOption {
            type = lib.types.nullOr lib.types.bool;
            default = null;
            description = "Public relay TLS override when behind a TLS-terminating reverse proxy.";
          };
        };

        inheritUserEnvironment = lib.mkOption {
          type = lib.types.nullOr lib.types.bool;
          default = null;
          description = "Whether to inherit the target user's profile PATH when running as a non-system user.";
        };

        environment = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          description = "Extra environment variables passed to the Paseo daemon.";
        };

        settings = lib.mkOption {
          type = (pkgs.formats.json { }).type;
          default = { };
          description = "Declarative `$PASEO_HOME/config.json` settings.";
        };

        apiTokenFile = lib.mkOption {
          type = lib.types.nullOr (lib.types.either lib.types.str lib.types.path);
          default = null;
          description = "Backend-agnostic path to a file providing the Paseo host password (`PASEO_PASSWORD`).";
        };

        apiToken = {
          file = lib.mkOption {
            type = lib.types.nullOr (lib.types.either lib.types.str lib.types.path);
            default = null;
            description = "Path to a file providing the Paseo host password (`PASEO_PASSWORD`).";
          };

          env = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Environment variable name holding the Paseo host password (`PASEO_PASSWORD`).";
          };

          command = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Shell command printing the Paseo host password (`PASEO_PASSWORD`) on stdout.";
          };
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = builtins.length secretSourcesCount <= 1;
            message = "agents.paseo: specify at most one of `apiTokenFile`, `apiToken.file`, `apiToken.env`, or `apiToken.command`.";
          }
          {
            assertion = cfg.apiToken.env == null || builtins.match "[A-Za-z_][A-Za-z0-9_]*" cfg.apiToken.env != null;
            message = "agents.paseo.apiToken.env must be a valid POSIX environment variable identifier.";
          }
        ];

        services.paseo = {
          enable = true;
          inherit (cfg)
            package
            user
            group
            port
            listenAddress
            openFirewall
            hostnames
            relay
            environment
            settings
            ;
          dataDir = lib.mkIf (cfg.dataDir != null) cfg.dataDir;
          inheritUserEnvironment = lib.mkIf (cfg.inheritUserEnvironment != null) cfg.inheritUserEnvironment;
        };

        systemd.services.paseo.serviceConfig = lib.mkIf hasSecretSource (
          {
            ExecStart = lib.mkForce "${wrappedServer}";
          }
          // lib.optionalAttrs (secretFile != null) {
            LoadCredential = [ "paseo-api-token:${toString secretFile}" ];
          }
        );
      };
    };

  agents.paseo = {
    description = "Enable Paseo server-side agent daemon";
    nixos =
      { lib, ... }:
      {
        imports = [ config.flake.nixosModules.default ];
        agents.paseo.enable = lib.mkDefault true;
      };
  };
}
