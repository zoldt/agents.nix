# AI tool package overlay, standard NixOS overlay module, and thin Den overlay aspect.
{
  config,
  inputs,
  ...
}:
{
  flake.overlays.default = final: _prev: {
    # Expose numtide/llm-agents.nix against its own pinned nixpkgs so builds hit its cache.
    llm-agents = inputs.llm-agents.packages.${final.stdenv.hostPlatform.system};
  };

  flake.nixosModules.overlay = {
    key = "agents.nix#nixosModules.overlay";
    nixpkgs.overlays = [ config.flake.overlays.default ];
  };

  agents.overlay = {
    description = "Apply the agents.nix nixpkgs overlay on NixOS hosts.";
    nixos.imports = [ config.flake.nixosModules.overlay ];
  };
}
