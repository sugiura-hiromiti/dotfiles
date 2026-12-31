{
  layers.base.core.home =
    { config, lib, ... }:
    {
      nixpkgs.config.allowUnfree = true;

      home = {
        stateVersion = "26.11";
        username = config.dotfiles.base.identity.account;
        # Home Manager の NixOS module も同じ値を書くので、
        # `mkDefault` にする。
        homeDirectory = lib.mkDefault config.dotfiles.base.paths.homeDirectory;
      };

      xdg.enable = true;
    };
}
