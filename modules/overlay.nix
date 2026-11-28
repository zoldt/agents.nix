{
  autolith,
  hermes-agent,
  llm-agents,
  ...
}: {
  # Packages from this flake's inputs, as `pkgs.<name>`. The Home Manager modules
  # also need zoldt/packages.nix's overlay (openwiki-cli, magpie-cli, magpie-desktop).
  flake.overlays.default = final: _prev: let
    inherit (final.stdenv.hostPlatform) system;
  in {
    # Prebuilt against llm-agents.nix's own nixpkgs, so they hit the numtide cache.
    llm-agents = llm-agents.packages.${system};
    autolith = autolith.packages.${system}.default;
    hermes-agent = hermes-agent.packages.${system}.default;
  };
}
