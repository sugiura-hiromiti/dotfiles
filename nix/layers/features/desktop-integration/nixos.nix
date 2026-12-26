# The NixOS part of desktop-integration: the profiles of Glide, which hold its
# logins. They are kept whichever Browser is selected, because a Host can also
# enable Glide without selecting it.
{
  layers.features.desktop-integration.nixos =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.features.desktop-integration.active {
        dotfiles.base.preservation.userDirectories = [ "${config.dotfiles.base.paths.dataHome}/glide" ];
      };
    };
}
