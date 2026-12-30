# desktop との連携：browser と、FileChooser の portal と、Org Protocol。
{
  layers.features.desktop-integration.common =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.desktop-integration;
    in
    {
      options.dotfiles.features.desktop-integration = {
        browser.provider = lib.mkOption {
          type = lib.types.nullOr (
            lib.types.enum [
              "firefox"
              "glide"
              "qutebrowser"
            ]
          );
          default = null;
          description = "使う Browser Provider。null なら、どれも使わない。";
        };
        fileChooser.provider = lib.mkOption {
          type = lib.types.nullOr (
            lib.types.enum (lib.optional pkgs.stdenv.hostPlatform.isLinux "termfilechooser")
          );
          default = null;
          description = ''
            使う FileChooser の Portal Provider。null なら、OS か session に任せる。
            XDG の portal がない Darwin では、null だけ。

            NixOS の中の Home は、system の portal の service を使う。単独の Home は、
            動かす OS の xdg-desktop-portal と標準の backend を使う。その
            xdg-desktop-portal には、user の data directory の `.portal` の file も
            探すものが要る（1.22.1 は探す）。`XDG_DATA_HOME` が既定の値でないなら、
            systemd の user の環境にも、同じ値を渡す。
          '';
        };
      };

      config.dotfiles.features.desktop-integration.requests = {
        session-gui = lib.mkIf (
          cfg.fileChooser.provider != null
        ) "dotfiles.features.desktop-integration.fileChooser.provider を、session の portal の設定で選ぶ";
        terminal =
          lib.mkIf (cfg.fileChooser.provider == "termfilechooser")
            "dotfiles.features.desktop-integration.fileChooser.provider = termfilechooser が、Yazi を terminal の中で開く";
      };
    };
}
