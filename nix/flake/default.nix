{ inputs }:
let
  inherit (inputs.nixpkgs) lib;
in
{
  imports = [
    # The mechanism (docs/flake-modules.md 3). It reads `nix/library/`,
    # `nix/layers/` and `nix/exception/`, and makes the outputs of the flake.
    (import ../loader { inherit lib; } {
      root = ../..;
      inherit inputs;
    })
    ../loader/flake-parts.nix
    (import ./checks.nix { inherit lib; })
  ];
}
