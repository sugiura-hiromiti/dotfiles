# The files of the repository that `nixos-bootstrap.nix` reads, by their path
# in the repository. The installer's fixture copies them into the repository
# that the end-to-end test installs from, so a file missing here stops that
# test.
{
  "nix/configurations/nixos-bootstrap.nix" = ./nixos-bootstrap.nix;
  "nix/modules/nixos/base/storage" = ../modules/nixos/base/storage;
  "nix/modules/nixos/base/impermanence" = ../modules/nixos/base/impermanence;
  "nix/modules/nixos/base/preservation.nix" = ../modules/nixos/base/preservation.nix;
  "nix/modules/shared/base/paths.nix" = ../modules/shared/base/paths.nix;
}
