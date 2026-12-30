# 読むのは NixOS の Host だけ（`nixos.nix`）。ほかでは、home は空に
# ならない。
{
  layers.base.preservation.home =
    { lib, ... }:
    {
      options.dotfiles.base.preservation.directories = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "起動をまたいで残す、home の中の directory の絶対 path。NixOS の Host が、primary account のものを残す。";
      };
    };
}
