{
  layers.base.core.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.core;
    in
    {
      options.dotfiles.base.core.stateVersion = lib.mkOption {
        type = lib.types.str;
        default = "26.11";
        description = "Home の state version。";
      };

      config = {
        nixpkgs.config.allowUnfree = true;

        home = {
          inherit (cfg) stateVersion;
          username = config.dotfiles.base.identity.account;
          # Home Manager の NixOS module も同じ値を書くので、
          # `mkDefault` にする。
          homeDirectory = lib.mkDefault config.dotfiles.base.paths.homeDirectory;
        };

        xdg.enable = true;
      };
    };
}
