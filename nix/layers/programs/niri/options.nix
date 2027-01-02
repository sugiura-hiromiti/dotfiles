{ lib, ... }:
{
  settings = lib.mkOption {
    # 上流の型は、2 か所に書いた list をつなぐ。同じ key に書いた 2 つの command が、
    # 黙って 1 つになるので、つなぐのは `_children` だけにする。
    type = lib.types.submodule {
      freeformType = lib.types.attrsOf lib.types.anything;
      options._children = lib.mkOption {
        type = lib.types.listOf lib.types.anything;
        default = [ ];
        description = "1 つずつが別の node になるもの（`spawn-at-startup`・`window-rule` など）。";
      };
    };
    default = { };
    description = "Niri の設定。Home Manager の `wayland.windowManager.niri.settings` と同じ形で書く。";
  };

  portals = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          package = lib.mkOption {
            type = lib.types.package;
            description = ''
              次の 3 つを持つ package。
              - `share/xdg-desktop-portal/portals/<name>.portal`
              - その `DBusName` が指す D-Bus service
              - その `SystemdService` が指す systemd の user unit
            '';
          };
          interfaces = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            description = "ほかの backend より優先する interface。";
          };
        };
      }
    );
    default = { };
    description = "user の portal backend。`.portal` の file の名前で引く。";
  };
}
