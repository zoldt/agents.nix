# Repo Nix dev shell inheriting Trent's portable nvf Neovim and Nix tooling from zoldt/dev.nix.
{ ... }:
{
  flake-file.inputs.dev = {
    url = "github:zoldt/dev.nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  perSystem =
    {
      config,
      inputs',
      pkgs,
      ...
    }:
    {
      devShells.nix = pkgs.mkShell {
        inputsFrom = [ inputs'.dev.devShells.nix ];
      };

      devShells.default = config.devShells.nix;
    };
}
