{
  layers.base.core.nixos =
    { config, lib, ... }:
    {
      nixpkgs.config.allowUnfree = lib.mkDefault true;

      system = {
        autoUpgrade = {
          enable = lib.mkDefault true;
          allowReboot = lib.mkDefault true;
          flake = lib.mkDefault "github:sugiura-hiromiti/dotfiles#${config.dotfiles.base.identity.name}";
        };
        stateVersion = "26.11";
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
}
