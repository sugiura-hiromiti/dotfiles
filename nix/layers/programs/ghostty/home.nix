# terminal emulator の Ghostty と、このリポジトリにある設定（`config/`）。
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
        # pkgs.ghostty は Linux 専用。pkgs.ghostty-bin は、上流が配る app。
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
