# Shared defaults, flake.homeModules option, agents.schema.conf, and { } stubs.
{ config, lib, ... }:
{
  # flake-parts declares flake.nixosModules but not flake.homeModules; declare it
  # with a deduplicating key wrapper so repeated imports across scopes merge once.
  options.flake.homeModules = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.deferredModule;
    default = { };
    apply = lib.mapAttrs (
      name: module: {
        key = "agents.nix#homeModules.${name}";
        imports = [ module ];
      }
    );
    description = "Home Manager modules.";
  };

  config = {
    # Initial { } stubs so consumers can wire planned exports without defensive shims.
    flake.homeModules.default = { };
    flake.nixosModules.default = { };
    flake.nixosModules.overlay = { };
    # flake.overlays uses types.uniq; mkDefault lets modules/packages override it cleanly.
    flake.overlays.default = lib.mkDefault (_final: _prev: { });

    agents.schema.conf = { };

    agents.base = {
      description = "Import agents.* option schemas for Home Manager and NixOS without enabling features.";
      homeManager.imports = [ config.flake.homeModules.default ];
      provides.to-users.homeManager.imports = [ config.flake.homeModules.default ];
      nixos.imports = [ config.flake.nixosModules.default ];
    };

    agents.overlay = { };
    agents.omp = { };
    agents.rules = { };
    agents.skills = { };
    agents.mcp = { };
    agents.paseo = { };
  };
}
