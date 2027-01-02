# Paseo NixOS daemon service (nixosModules.default) and thin Den aspect.
{ config, inputs, ... }:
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
      secretLib = import ./_secret-source.nix { inherit lib; };

      # Upstream `paseo daemon run` reads PASEO_PASSWORD for foreground daemon auth.
      secretSetup = secretLib.exportEnvScript {
        envVar = "PASEO_PASSWORD";
        secret = cfg.apiToken;
        credentialName = "paseo-api-token";
      };

      runPaseo = pkgs.writeShellApplication {
        name = "paseo-daemon";
        text = ''
          ${secretSetup}
          exec ${lib.getExe cfg.package} daemon run
        '';
      };
    in
    {
      key = "agents.nix#nixosModules.paseo";

      options.agents.paseo = {
        enable = lib.mkEnableOption "Paseo daemon service";

        package = lib.mkOption {
          type = lib.types.package;
          default = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.paseo;
          defaultText = lib.literalExpression "inputs.llm-agents.packages.\${pkgs.stdenv.hostPlatform.system}.paseo";
          description = "Paseo package to run.";
        };

        user = lib.mkOption {
          type = lib.types.str;
          default = "paseo";
          description = "System user under which the Paseo daemon runs.";
        };

        group = lib.mkOption {
          type = lib.types.str;
          default = "paseo";
          description = "System group under which the Paseo daemon runs.";
        };

        stateDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/paseo";
          description = "State directory (PASEO_HOME) for the Paseo daemon.";
        };

        listen = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1:6767";
          description = "Listen address and port passed via PASEO_LISTEN.";
        };

        hostnames = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Allowed hostnames passed via PASEO_HOSTNAMES.";
        };

        webUi.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable Paseo's built-in web UI (PASEO_WEB_UI_ENABLED).";
        };

        relay.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable Paseo's outbound relay (PASEO_RELAY_ENABLED).";
        };

        trustedProxies = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Trusted reverse proxy entries passed via PASEO_TRUSTED_PROXIES.";
        };

        apiToken = lib.mkOption {
          type = secretLib.secretSourceType;
          default = { };
          description = "Backend-agnostic secret source for Paseo foreground daemon authentication.";
        };

        extraPackages = lib.mkOption {
          type = lib.types.listOf lib.types.package;
          default = [ ];
          description = "Extra packages added to the Paseo daemon service PATH.";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = secretLib.countSet cfg.apiToken <= 1;
            message = "agents.paseo.apiToken: specify at most one of `file`, `env`, or `command`.";
          }
        ];

        users.users.${cfg.user} = lib.mkIf (cfg.user == "paseo") {
          isSystemUser = true;
          inherit (cfg) group;
          home = cfg.stateDir;
          createHome = true;
        };

        users.groups.${cfg.group} = lib.mkIf (cfg.group == "paseo") { };

        systemd.services.paseo = {
          description = "Paseo agent daemon";
          wantedBy = [ "multi-user.target" ];
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          path = [ cfg.package ] ++ cfg.extraPackages;

          environment = {
            PASEO_HOME = cfg.stateDir;
            PASEO_LISTEN = cfg.listen;
            PASEO_WEB_UI_ENABLED = lib.boolToString cfg.webUi.enable;
            PASEO_RELAY_ENABLED = lib.boolToString cfg.relay.enable;
          }
          // lib.optionalAttrs (cfg.hostnames != [ ]) {
            PASEO_HOSTNAMES = lib.concatStringsSep "," cfg.hostnames;
          }
          // lib.optionalAttrs (cfg.trustedProxies != [ ]) {
            PASEO_TRUSTED_PROXIES = lib.concatStringsSep "," cfg.trustedProxies;
          };

          serviceConfig = {
            Type = "simple";
            User = cfg.user;
            Group = cfg.group;
            WorkingDirectory = cfg.stateDir;
            ExecStart = lib.getExe runPaseo;
            Restart = "on-failure";
            RestartSec = 5;
          }
          // lib.optionalAttrs (cfg.stateDir == "/var/lib/paseo") {
            StateDirectory = "paseo";
          }
          // lib.optionalAttrs (cfg.apiToken.file != null) {
            LoadCredential = [ "paseo-api-token:${toString cfg.apiToken.file}" ];
          };
        };
      };
    };

  agents.paseo = {
    description = "Enable the Paseo NixOS daemon service.";
    nixos = {
      imports = [ config.flake.nixosModules.default ];
      agents.paseo.enable = true;
    };
  };
}
