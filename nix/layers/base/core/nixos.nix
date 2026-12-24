{
  layers.base.core.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.core;
    in
    {
      options.dotfiles.base.core = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to configure baseline NixOS system settings.";
        };

        stateVersion = lib.mkOption {
          type = lib.types.str;
          default = "26.11";
          description = "NixOS state version for baseline hosts.";
        };
      };

      config = lib.mkIf cfg.enable {
        nixpkgs = {
          config = {
            allowUnfree = lib.mkDefault true;
          };
        };

        system = {
          autoUpgrade = {
            enable = lib.mkDefault true;
            allowReboot = lib.mkDefault true;
            flake = lib.mkDefault "github:sugiura-hiromiti/dotfiles#${config.dotfiles.base.identity.name}";
          };
          inherit (cfg) stateVersion;
        };

        nix = {
          settings = {
            auto-optimise-store = lib.mkDefault true;
            experimental-features = [
              "nix-command"
              "flakes"
            ];
          };
        };

        programs = {
          nix-ld = {
            enable = lib.mkDefault true;
          };
        };
      };
    };
}
