# The Home part of preservation: the directories of the home that their
# owners ask to keep across boots. A NixOS Host keeps those of the Home of its
# primary account (`nixos.nix`); elsewhere the home is not emptied, and
# nothing reads them.
{
  layers.base.preservation.home =
    { lib, ... }:
    {
      options.dotfiles.base.preservation.directories = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Directories of the home to keep across boots, as absolute paths in the home directory, such as the ones below the XDG base directories of the base unit `paths`. A NixOS Host keeps those of its primary account.";
      };
    };
}
