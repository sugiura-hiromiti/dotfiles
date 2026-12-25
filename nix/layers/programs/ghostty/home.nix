# Ghostty, the terminal emulator, with the configuration of the repository
# (`config/`).
{
  layers.programs.ghostty.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.ghostty.active {
        # pkgs.ghostty is for Linux only. pkgs.ghostty-bin is the upstream app.
        home.packages = [
          (if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty)
        ];
        xdg.configFile."ghostty" = {
          source = ./config;
          recursive = true;
        };
      };
    };
}
