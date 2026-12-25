# The files of the repository that the configuration of the installer's
# fixture reads, by their path in the repository: `nixos-bootstrap.nix` and
# the modules that it imports, and the mechanism (`nix/loader/`,
# `nix/library/`) with the units that the installer relies on in the
# configuration it installs, which the fixture's flake reads through the
# mechanism, as the configurations read the layers. The installer's fixture
# copies them into the repository that the end-to-end test installs from, so
# a file missing here stops that test. The tests that evaluate the bootstrap
# in place get the modules of these units from `nix/checks.nix`.
{
  "nix/configurations/nixos-bootstrap.nix" = ./nixos-bootstrap.nix;
  "nix/loader" = ../loader;
  "nix/library" = ../library;
  "nix/layers/base/storage" = ../layers/base/storage;
  "nix/layers/base/impermanence" = ../layers/base/impermanence;
  "nix/modules/nixos/base/impermanence" = ../modules/nixos/base/impermanence;
  "nix/modules/nixos/base/preservation.nix" = ../modules/nixos/base/preservation.nix;
  "nix/modules/shared/base/paths.nix" = ../modules/shared/base/paths.nix;
}
