# The files of the repository that the configuration of the installer's
# fixture reads, by their path in the repository: `nixos-bootstrap.nix`, and
# the mechanism (`nix/loader/`, `nix/library/`) with the units that the
# installer relies on in the configuration it installs and the units whose
# entries they read, which the fixture's flake reads through the mechanism,
# as the configurations read the layers.
# The installer's fixture copies them into the repository that the
# end-to-end test installs from, so a file missing here stops that test. The
# tests that evaluate the bootstrap in place get the modules of these units
# from `nix/checks.nix`.
{
  "nix/configurations/nixos-bootstrap.nix" = ./nixos-bootstrap.nix;
  "nix/loader" = ../loader;
  "nix/library" = ../library;
  "nix/layers/base/identity" = ../layers/base/identity;
  "nix/layers/base/storage" = ../layers/base/storage;
  "nix/layers/base/impermanence" = ../layers/base/impermanence;
  "nix/layers/base/paths" = ../layers/base/paths;
  "nix/layers/base/users" = ../layers/base/users;
  "nix/layers/base/preservation" = ../layers/base/preservation;
  "nix/layers/base/hardware" = ../layers/base/hardware;
  "nix/layers/base/networking" = ../layers/base/networking;
  "nix/layers/base/remote-access" = ../layers/base/remote-access;
}
