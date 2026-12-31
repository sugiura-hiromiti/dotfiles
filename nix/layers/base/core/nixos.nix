{
  layers.base.core.nixos =
    { config, ... }:
    {
      nixpkgs.config.allowUnfree = true;

      system = {
        autoUpgrade = {
          enable = true;
          allowReboot = true;
          flake = "github:sugiura-hiromiti/dotfiles#${config.dotfiles.base.identity.name}";
        };
        stateVersion = "26.11";
      };

      nix.settings = {
        auto-optimise-store = true;
        experimental-features = [
          "nix-command"
          "flakes"
        ];
      };

      programs.nix-ld.enable = true;
    };
}
