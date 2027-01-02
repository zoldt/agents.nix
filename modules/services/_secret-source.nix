# Backend-agnostic typed secret-source submodule ({ file; env; command; }).
{ lib }:
{
  secretSourceType = lib.types.submodule {
    options = {
      file = lib.mkOption {
        type = lib.types.nullOr (lib.types.either lib.types.path lib.types.str);
        default = null;
        description = "Path to a file containing the secret.";
      };

      env = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Name of an environment variable holding the secret.";
      };

      command = lib.mkOption {
        type = lib.types.nullOr (lib.types.either lib.types.str (lib.types.listOf lib.types.str));
        default = null;
        description = "Command (string or argv list) whose stdout provides the secret.";
      };
    };
  };

  countSet = src: lib.count (x: x != null) [ src.file src.env src.command ];

  # Emit shell lines that resolve `secret` into `envVar` without putting secrets in /nix/store.
  exportEnvScript =
    {
      envVar,
      secret,
      credentialName,
    }:
    if secret.file != null then
      ''
        ${envVar}="$(< "$CREDENTIALS_DIRECTORY/${credentialName}")"
        export ${envVar}
      ''
    else if secret.env != null then
      ''
        ${envVar}="$(printenv ${lib.escapeShellArg secret.env})"
        export ${envVar}
      ''
    else if secret.command != null then
      let
        cmdExec =
          if builtins.isList secret.command then
            lib.escapeShellArgs secret.command
          else
            "sh -c ${lib.escapeShellArg secret.command}";
      in
      ''
        ${envVar}="$(${cmdExec})"
        export ${envVar}
      ''
    else
      "";
}
