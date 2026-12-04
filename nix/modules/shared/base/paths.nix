# The location of this repository on every target. The assembly
# (`nix/configurations/common.nix`) writes it; modules read it instead of
# writing `~/dotfiles`. It imports nothing, so that the installer's fixture
# can copy it alone.
{ lib, ... }:
{
  options.dotfiles.paths.repository = lib.mkOption {
    type = lib.types.str;
    description = "Absolute path of the dotfiles repository: `dotfiles` in the home directory of the configuration's account (on NixOS and nix-darwin, the primary account).";
  };
}
