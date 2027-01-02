{ inputs, ... }:
{
  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    {
      devShells.nix = pkgs.mkShell {
        inputsFrom = [ inputs.dev.devShells.${system}.nix ];
      };
      devShells.default = config.devShells.nix;
    };
}
