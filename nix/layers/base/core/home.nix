{
  layers.base.core.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.core;
    in
    {
      options.dotfiles.base.core = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to configure baseline Home Manager settings.";
        };

        stateVersion = lib.mkOption {
          type = lib.types.str;
          default = "26.11";
          description = "Home Manager state version for baseline Homes.";
        };

        homeDirectory = lib.mkOption {
          type = lib.types.str;
          description = "The home directory of the user: `home.homeDirectory`.";
        };
      };

      config = lib.mkIf cfg.enable {
        nixpkgs.config.allowUnfree = true;

        home = {
          inherit (cfg) stateVersion;
          username = config.dotfiles.base.identity.account;
          # A default, because Home Manager's NixOS module writes the same value.
          homeDirectory = lib.mkDefault cfg.homeDirectory;
        };

        xdg.enable = true;
      };
    };
}
