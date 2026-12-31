{
  layers.base.core.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.core;
    in
    {
      options.dotfiles.base.core.stateVersion = lib.mkOption {
        type = lib.types.str;
        default = "26.11";
        description = "system の state version。";
      };

      config = {
        nixpkgs.config.allowUnfree = lib.mkDefault true;

        system = {
          autoUpgrade = {
            enable = lib.mkDefault true;
            allowReboot = lib.mkDefault true;
            flake = lib.mkDefault "github:sugiura-hiromiti/dotfiles#${config.dotfiles.base.identity.name}";
          };
          inherit (cfg) stateVersion;
        };

        nix.settings = {
          auto-optimise-store = lib.mkDefault true;
          experimental-features = [
            "nix-command"
            "flakes"
          ];
        };

        programs.nix-ld.enable = lib.mkDefault true;
      };
    };
}
