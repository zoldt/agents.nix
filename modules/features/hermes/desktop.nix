{
  flake.modules.homeManager.hermes-desktop =
    # Hermes Desktop attached to a remote Hermes (its dashboard backend), not a
    # backend of its own. The app reads the remote's URL and session token from
    # HERMES_DESKTOP_REMOTE_URL and HERMES_DESKTOP_REMOTE_TOKEN; the wrapper
    # reads the token from a file at launch, so it stays out of the store. The
    # remote must run with the same token (HERMES_DASHBOARD_SESSION_TOKEN).
    {
      config,
      lib,
      pkgs,
      ...
    }: let
      cfg = config.zoldt.agents.hermes-desktop;
      app = pkgs.llm-agents.hermes-desktop;
      wrapped = pkgs.symlinkJoin {
        name = "hermes-desktop-remote-${app.version}";
        paths = [app];
        nativeBuildInputs = [pkgs.makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/hermes-desktop \
            --set HERMES_DESKTOP_REMOTE_URL ${lib.escapeShellArg cfg.remoteUrl} \
            --run 'export HERMES_DESKTOP_REMOTE_TOKEN="$(cat ${lib.escapeShellArg cfg.tokenFile})"'
        '';
        inherit (app) meta;
      };
    in {
      options.zoldt.agents.hermes-desktop = {
        remoteUrl = lib.mkOption {
          type = lib.types.str;
          example = "https://hermes.example.com";
          description = "The remote Hermes dashboard to attach to.";
        };
        tokenFile = lib.mkOption {
          type = lib.types.str;
          example = "/run/secrets/hermes-desktop-token";
          description = "File holding the remote's dashboard session token.";
        };
      };

      config.home.packages = [wrapped];
    };
}
