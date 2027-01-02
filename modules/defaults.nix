{ config, lib, ... }:
{
  # Ensure standard flake outputs exist even before every domain module is populated.
  flake.homeModules.default = { };
  flake.nixosModules.default = { };
  flake.overlays.default = lib.mkDefault (_final: _prev: { });

  # Optional typed per-user/home harness tunables imported into den.schema.conf by consumers.
  agents.schema.conf = { };

  # Thin base aspect importing the single-source-of-truth modules without enabling any feature.
  agents.base = {
    description = "Base agents.nix option schema for Home Manager and NixOS";
    homeManager.imports = [ config.flake.homeModules.default ];
    nixos.imports = [ config.flake.nixosModules.default ];
    provides.to-users.homeManager.imports = [ config.flake.homeModules.default ];
  };
}
