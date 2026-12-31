# file の種類と URL scheme を開く、既定の app。
{
  layers.features.file-associations.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.dotfiles) features programs;
      inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;

      # 分類ごとの既定の Program。Program が、分類に、その platform で開くものを
      # 登録していなければ、既定にはならない。
      selected = lib.filterAttrs (_: program: program != null && programs.${program}.active) {
        video = "mpv";
        audio = "mpv";
        image = "mpv";
        browser = features.desktop-integration.browser.selected;
        # Yazi は、xdg-terminal-exec を通して、terminal の中で開く。
        directory = if programs.terminal-exec.active then "yazi" else null;
        textEditor = "emacs";
      };

      # 分類ごとの handler を、それが開くもの（`opened`）ごとの app（`app`）にする。
      entriesOf =
        platform: opened: app:
        lib.concatMapAttrs (
          category: program:
          let
            handler = config.dotfiles.base.providers.handler.${program}.${platform};
          in
          lib.optionalAttrs (handler != null) (
            lib.genAttrs (handler.${opened}.${category} or [ ]) (_: app handler)
          )
        ) selected;
    in
    {
      dotfiles.base = {
        mime-apps.defaultApplications = lib.mkIf isLinux (
          entriesOf "linux" "mimeTypes" (handler: [ handler.desktopId ])
          // lib.optionalAttrs (programs.emacs.active && programs.emacs.orgProtocol.enable) {
            "x-scheme-handler/org-protocol" = [ "org-protocol.desktop" ];
          }
        );
        launch-services = lib.mkIf isDarwin (
          lib.genAttrs [ "types" "schemes" ] (kind: entriesOf "darwin" kind (handler: handler.app))
        );
      };
    };
}
