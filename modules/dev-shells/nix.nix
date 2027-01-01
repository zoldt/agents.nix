{ ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      nixShell = pkgs.mkShell {
        packages = [
          pkgs.nixd
          pkgs.alejandra
        ];
      };
    in
    {
      devShells.default = nixShell;
      devShells.nix = nixShell;
    };
}
