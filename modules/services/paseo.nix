{ ... }:
let
  # Keep service definition and sops secret declaration in separate NixOS modules
  # so `imports` never sits inside `lib.mkIf`, and gate `sops.secrets` on
  # `options ? sops` so hosts without `sops-nix` evaluate cleanly.
  serviceModule =
    { pkgs, ... }:
    {
      users.groups.paseo = { };
      users.users.paseo = {
        isSystemUser = true;
        group = "paseo";
        home = "/var/lib/paseo";
      };

      systemd.services.paseo = {
        description = "Paseo multi-agent orchestration daemon";
        wantedBy = [ "multi-user.target" ];
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];

        serviceConfig = {
          User = "paseo";
          Group = "paseo";
          StateDirectory = "paseo";
          WorkingDirectory = "/var/lib/paseo";
          # Placeholder entrypoint until `paseo` is packaged under `modules/packages/`.
          ExecStart = "${pkgs.coreutils}/bin/true";
          Restart = "on-failure";
          RestartSec = "5s";
        };
      };
    };

  sopsModule =
    {
      config,
      lib,
      options,
      ...
    }:
    lib.mkIf (options ? sops) {
      sops.secrets."paseo-api-token" = {
        owner = "paseo";
        group = "paseo";
        mode = "0400";
      };

      systemd.services.paseo.serviceConfig.LoadCredential =
        "paseo-api-token:${config.sops.secrets."paseo-api-token".path}";
    };
in
{
  agents.paseo = {
    description = "Server-side Paseo agent orchestration service";
    nixos.imports = [
      serviceModule
      sopsModule
    ];
  };
}
