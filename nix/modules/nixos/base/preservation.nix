# The state that the owners of other modules keep across boots.
# `impermanence/preservation.nix` adds it to what every system keeps. It only
# declares options, so that a module that contributes evaluates without the
# installer's bootstrap module.
{ lib, ... }:
{
  options.dotfiles.nixos.preservation = {
    directories = lib.mkOption {
      type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
      default = [ ];
      description = "System directories to keep, as items of the upstream `preservation.preserveAt.<path>.directories`.";
    };

    userDirectories = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Directories of the primary account to keep, relative to its home directory.";
    };
  };
}
