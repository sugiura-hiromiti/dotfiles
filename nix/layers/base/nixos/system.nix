{ identity, ... }:
{
  autoUpgrade = {
    enable = true;
    allowReboot = true;
    flake = "github:sugiura-hiromiti/dotfiles#${identity.name}";
  };
  stateVersion = "26.11";
}
