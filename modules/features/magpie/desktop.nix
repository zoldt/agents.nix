{
  flake.modules.homeManager.magpie-desktop =
    # Magpie's desktop app: it *is* the gateway (the app runs `magpie serve`'s
    # engine itself). Select this or the headless magpie-cli aspect for a home.
    #
    # The unit below is what `magpie daemon install` writes (docs/reference.md,
    # "As a background service"), mirrored directive for directive so magpie's own
    # tooling still recognises it: the same file path
    # (`~/.config/systemd/user/magpie.service`), description, ordering, restart
    # policy and `WantedBy=default.target`. The one intended difference is the
    # binary: the desktop build's `magpie serve` rather than the CLI package's.
    # Keep it in step if that output changes — check with
    #   HOME=/tmp/x magpie daemon install --no-web && cat /tmp/x/.config/systemd/user/magpie.service
    #
    # It runs at login rather than with the graphical session, because the gateway
    # is what every agent talks to, not the window; on a host where agents work
    # before anyone logs in, set `users.users.<name>.linger = true;` (the
    # declarative `loginctl enable-linger`) so systemd starts it at boot. The app
    # opened by hand afterwards *uses* this service's gateway, so there is no port
    # fight. Don't run `magpie autostart on` here: its `~/.config/autostart/
    # magpie.desktop` hard-codes a store path and races this unit for the port.
    #
    # With `remote` set, this magpie takes its providers, routing, MCP servers,
    # skills and prompts from another magpie (a "Remote magpie", added with a
    # gateway key that may use all of it); this one only wires the local agents.
    {
      config,
      lib,
      pkgs,
      ...
    }: let
      cfg = config.zoldt.agents.magpie-desktop;
      magpie = "${pkgs.magpie-desktop}/bin/magpie-desktop";
    in {
      options.zoldt.agents.magpie-desktop.remote = lib.mkOption {
        default = null;
        description = "Another magpie to take every setting from.";
        type = lib.types.nullOr (lib.types.submodule {
          options = {
            url = lib.mkOption {
              type = lib.types.str;
              example = "https://magpie.example.com";
              description = "Its gateway address.";
            };
            keyFile = lib.mkOption {
              type = lib.types.str;
              description = "File holding a gateway key that may use all of it.";
            };
            id = lib.mkOption {
              type = lib.types.str;
              default = "home";
              description = "The provider id it gets here; its models are <id>/…";
            };
          };
        });
      };

      config = {
        home.packages = [pkgs.magpie-desktop];

        # Add the remote once, and keep its key in step with the file after.
        systemd.user.services.magpie-remote = lib.mkIf (cfg.remote != null) {
          Unit = {
            Description = "magpie: use ${cfg.remote.url}";
            After = ["magpie.service"];
            Wants = ["magpie.service"];
          };
          Service = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = toString (pkgs.writeShellScript "magpie-remote" ''
              set -eu
              key="$(cat ${lib.escapeShellArg cfg.remote.keyFile})"
              if ${magpie} provider ${lib.escapeShellArg cfg.remote.id} >/dev/null 2>&1; then
                ${magpie} provider key ${lib.escapeShellArg cfg.remote.id} "$key"
              else
                ${magpie} provider add remote-magpie "$key" \
                  url=${lib.escapeShellArg cfg.remote.url} id=${lib.escapeShellArg cfg.remote.id}
              fi
            '');
          };
          Install.WantedBy = ["default.target"];
        };

        systemd.user.services.magpie = {
          Unit = {
            Description = "magpie gateway";
            Wants = ["network-online.target"];
            After = ["network-online.target"];
          };
          Service = {
            Type = "simple";
            ExecStart = "${pkgs.magpie-desktop}/bin/magpie-desktop serve";
            Restart = "on-failure";
            RestartSec = 5;
            Environment = [
              # `magpie daemon install` records the PATH it was installed from; on
              # Nix the profile directories are the equivalent, and through them the
              # agents and MCP servers it starts find node, bun and the agent CLIs.
              "PATH=/run/wrappers/bin:${config.home.profileDirectory}/bin:/run/current-system/sw/bin"
            ];
          };
          Install.WantedBy = ["default.target"];
        };
      };
    };
}
