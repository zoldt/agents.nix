{
  self,
  agents,
  lib,
  ...
}:
let
  # Minimal immutable overlay for `omp`; mutable auth, OAuth, and session state
  # stay in `$HOME/.omp/agent`. Empty YAML mapping `{ }` is required because
  # `PI_CONFIG_FILES` treats non-mapping documents as hard errors.
  mkWrappedOmp =
    {
      pkgs,
      baseOmp,
    }:
    let
      ompConfig = (pkgs.formats.yaml { }).generate "omp-config.yml" { };
    in
    pkgs.symlinkJoin {
      name = "omp-${baseOmp.version or "wrapped"}";
      paths = [ baseOmp ];
      nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
      postBuild = ''
        wrapProgram "$out/bin/omp" \
          --prefix PI_CONFIG_FILES : "${ompConfig}"
      '';
      meta = baseOmp.meta or { mainProgram = "omp"; };
    };

  hmModule =
    { pkgs, ... }:
    {
      home.packages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.omp
      ];
    };
in
{
  flake-file.inputs.llm-agents = {
    # Keep `nixpkgs` unfollowed so builds hit the numtide binary cache.
    url = lib.mkDefault "github:numtide/llm-agents.nix";
  };

  perSystem =
    {
      pkgs,
      inputs',
      ...
    }:
    {
      packages.omp = mkWrappedOmp {
        inherit pkgs;
        baseOmp = inputs'.llm-agents.packages.omp;
      };
    };

  # Compose shared rules, skills, and MCP aspects (currently `{ }` stubs) and
  # deliver Home Manager config for both user/standalone-home and host inclusion.
  agents.omp = {
    description = "Wrapped oh-my-pi (omp) AI coding agent harness";
    includes = [
      agents.rules
      agents.skills
      agents.mcp
    ];
    homeManager = hmModule;
    provides.to-users.homeManager = hmModule;
  };
}
