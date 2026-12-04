{
  accountName,
  account,
  pkgs,
  config,
  lib,
  ...
}:
let
  mypkgs = import ../pkg {
    inherit pkgs;
  };
in
{
  nixpkgs.config.allowUnfree = true;

  home = {
    username = accountName;
    # A default, because Home Manager's NixOS module writes the same value.
    homeDirectory = lib.mkDefault account.homeDirectory;
    stateVersion = "26.11";
    sessionVariables = {
      XDG_CONFIG_HOME = "${config.home.homeDirectory}/.config";
      XDG_DATA_HOME = "${config.home.homeDirectory}/.local/share";
      XDG_STATE_HOME = "${config.home.homeDirectory}/.local/state";
      XDG_CACHE_HOME = "${config.home.homeDirectory}/.cache";
    };
    packages = mypkgs ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.wl-clipboard-rs ];
  };

  xdg.enable = true;
}
