# preservation の Home の部分。home の directory のうち、その所有者が、
# 起動をまたいで残すように頼むもの。NixOS の Host は、primary account の
# Home が頼むものを残す（`nixos.nix`）。ほかでは home が空にならないので、
# これを読むものはない。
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
