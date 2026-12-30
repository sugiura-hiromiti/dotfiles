# Provider の表。Provider の Program が自分を登録し、Feature が、
# 選んだ項目を読む。どの Host も選んでいない Provider も、消さない。
# Host が、選択を変えるだけで切り替えられるようにするため。
{
  layers.base.providers.home =
    { lib, ... }:
    let
      table =
        description: options:
        lib.mkOption {
          type = lib.types.attrsOf (lib.types.submodule { inherit options; });
          default = { };
          inherit description;
        };

      # Program が、1 つの platform のために登録するもの。
      registration =
        description: options:
        lib.mkOption {
          type = lib.types.nullOr (lib.types.submodule { inherit options; });
          default = null;
          inherit description;
        };

      # Handler が開くものを並べる option。
      byCategory = description: {
        type = lib.types.attrsOf (lib.types.listOf lib.types.str);
        description = ''
          ${description}。`dotfiles.features.file-associations.handlers` の分類
          （`video`・`audio`・`image`・`browser`・`directory`・`textEditor`）で引く。
        '';
      };
    in
    {
      options.dotfiles.base.providers = {
        browser =
          table
            ''
              Browser Provider。Program の名前で引き、
              `dotfiles.features.desktop-integration.browser.provider` で選ぶ。
            ''
            {
              command = lib.mkOption {
                type = lib.types.str;
                description = "Browser を起動する、shell 用に escape した command。Program の最終的な package から作る。";
              };
            };

        handler =
          table
            ''
              既定の app にできる Program（Handler）。Program の名前で引き、
              `dotfiles.features.file-associations.handlers` で選ぶ。
            ''
            {
              linux = registration "Linux で既定になる desktop entry。null なら、Linux では既定にならない。" {
                desktopId = lib.mkOption {
                  type = lib.types.str;
                  description = "下の MIME type を開く entry の desktop file ID。";
                };
                mimeTypes = lib.mkOption (byCategory "entry が開く MIME type");
              };
              darwin = registration "macOS で既定になる app。null なら、macOS では既定にならない。" {
                app = lib.mkOption {
                  type = lib.types.pathInStore;
                  description = "下の file の種類と URL scheme を開く .app。Program が入れる。";
                };
                types = lib.mkOption (
                  byCategory "app が開く file の種類（点の付いた拡張子か、uniform type identifier）"
                  // {
                    default = { };
                  }
                );
                schemes = lib.mkOption (byCategory "app が開く URL scheme" // { default = { }; });
              };
            };

        portal =
          table
            ''
              Portal Provider。Home が登録できる、user の portal backend。
              `.portal` の file の名前で引き、
              `dotfiles.features.desktop-integration.fileChooser.provider` などで選ぶ。
            ''
            {
              package = lib.mkOption {
                type = lib.types.package;
                description = ''
                  次の 3 つを持つ package。
                  - `share/xdg-desktop-portal/portals/<name>.portal`
                  - その `DBusName` が指す D-Bus service
                  - その `SystemdService` が指す systemd の user unit
                '';
              };
            };

        terminal =
          table
            ''
              Terminal Provider。Program の名前で引き、
              `dotfiles.features.terminal.provider` で選ぶ。
            ''
            {
              package = lib.mkOption {
                type = lib.types.package;
                description = "Feature の terminal が入れる package。";
              };
              appId = lib.mkOption { type = lib.types.str; };
              desktopId = lib.mkOption {
                type = lib.types.str;
                description = "package が入れる desktop entry の desktop file ID。`Terminal=true` の entry のために、xdg-terminal-exec が起動する。";
              };
              mkCommand = lib.mkOption {
                type = lib.types.functionTo lib.types.str;
                description = ''
                  Terminal を起動する、shell 用に escape した command を返す。
                  実行 file は、この項目の最終的な `package` から取る。
                  型では確かめられないので、Provider が、次の引数の意味を守る。
                  - `appId`（既定は null）：window の application ID。
                  - `wait`（既定は false）：true なら、中で動かす command が終わるまで
                    終わらない。false でも、切り離すとは限らない。
                  - `withCommand`（既定は false）：true なら、中で動かす program と
                    その引数を、呼び出す側が後ろに足せる。false なら、そのための
                    flag を付けない。
                '';
              };
            };
      };
    };
}
