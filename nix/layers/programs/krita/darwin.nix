# Krita, the painting application, with the Homebrew cask.
{
  layers.programs.krita.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.krita.active {
        dotfiles.base.homebrew.casks = [ "krita" ];
      };
    };
}
