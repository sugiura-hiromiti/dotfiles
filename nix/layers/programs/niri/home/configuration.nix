# Niri の設定。node の意味は https://niri-wm.github.io/niri/ に、Nix での書き方は
# Home Manager の `wayland.windowManager.niri.settings` にある。
{
  config,
  lib,
  library,
  ...
}:
let
  directories = library.directories.under config.home.homeDirectory;
  presets._children = map (proportion: { inherit proportion; }) [
    0.33333
    0.5
    0.66667
    1.0
  ];
  red = {
    active-color = "#f38ba8";
    inactive-color = "#7d0d2d";
  };
in
{
  wayland.windowManager.niri = {
    enable = true;
    inherit (config.dotfiles.programs.niri) settings;
    # session の unit と portal は、NixOS の `programs.niri` が入れる。
    systemd.enable = false;
    portalPackage = null;
  };

  dotfiles.programs.niri.settings = {
    input = {
      keyboard = {
        repeat-delay = 200;
        repeat-rate = 80;
      };
      touchpad = {
        tap = { };
        natural-scroll = { };
        accel-speed = 1.0;
        scroll-factor = 2.0;
      };
      warp-mouse-to-focus = { };
      focus-follows-mouse = { };
    };

    layout = {
      gaps = 10;
      center-focused-column = "never";
      empty-workspace-above-first = { };
      always-center-single-column = { };
      preset-column-widths = presets;
      preset-window-heights = presets;
      default-column-width.proportion = 0.33333;
      focus-ring = {
        width = 3;
        active-gradient._props = {
          from = "#77c5ff";
          to = "#bf6300";
          angle = 85;
        };
        inactive-gradient._props = {
          from = "#000000";
          to = "#ffffff";
          angle = 15;
          relative-to = "workspace-view";
        };
        urgent-color = "#9b0000";
      };
      tab-indicator = {
        position = "bottom";
        gaps-between-tabs = 5;
        corner-radius = 2;
        width = 4;
        gap = -10;
      };
    };

    blur = {
      passes = 5;
      offset = 1;
      saturation = 2.5;
    };
    overview.zoom = 0.6;
    recent-windows = {
      highlight = {
        active-color = "#74c7ecaa";
        corner-radius = 30;
      };
      previews = {
        max-height = 840;
        max-scale = 0.7;
      };
    };

    hotkey-overlay.skip-at-startup = { };
    # 半透明の window の後ろに、focus ring が塗りつぶされて見えないようにする。
    # 変えたら、app を開き直すまで効かない。
    prefer-no-csd = { };
    screenshot-path = "${directories.screenshots}/Screenshot from %Y-%m-%d %H-%M-%S.png";

    # 後の rule が勝つので、Feature が足す rule より先に置く。
    _children = lib.mkBefore [
      {
        output = {
          _args = [ "Virtual-1" ];
          mode = "3840x2160";
          scale = 1.0;
          transform = "normal";
          position._props = {
            x = 0;
            y = 0;
          };
          backdrop-color = "#1f1e33";
        };
      }
      {
        output = {
          _args = [ "Shenzhen KTC Technology Group M27P6 0000000000000" ];
          scale = 1;
        };
      }
      {
        output = {
          _args = [ "Chimei Innolux Corporation 0x1249 Unknown" ];
          scale = 1;
        };
      }

      { workspace = "main"; }

      {
        window-rule = {
          match._props.is-active = false;
          opacity = 0.7;
          background-effect = {
            xray = true;
            blur = true;
          };
        };
      }
      # browser の小窓は、左下に浮かせて、透けさせず、focus も取らせない。Glide は
      # focus を自分で求めるので、`open-focused` だけでは止まらない。
      {
        window-rule = {
          match._props.title = "^Picture-in-Picture$";
          open-floating = true;
          open-focused = false;
          on-xdg-activate = "ignore";
          default-floating-position._props = {
            x = 0;
            y = 0;
            relative-to = "bottom-left";
          };
          opacity = 1.0;
        };
      }
      # 画面共有中の window は、赤くする。
      {
        window-rule = {
          match._props.is-window-cast-target = true;
          focus-ring = red;
          tab-indicator = red;
        };
      }
      # password manager は、画面の取り込みに映さない。
      {
        window-rule._children = [
          { match._props.app-id = ''^org\.keepassxc\.KeePassXC$''; }
          { match._props.app-id = ''^org\.gnome\.World\.Secrets$''; }
          { block-out-from = "screen-capture"; }
        ];
      }
      {
        window-rule = {
          geometry-corner-radius = 15;
          clip-to-geometry = true;
        };
      }

      {
        layer-rule = {
          match._props.namespace = "^noctalia-backdrop";
          place-within-backdrop = true;
        };
      }
      {
        layer-rule = {
          match._props.namespace = "^noctalia-(notification|dock|panel|attached-panel|osd)$";
          background-effect.blur = true;
        };
      }
      {
        layer-rule = {
          match._props.namespace = "^noctalia-bar-.+$";
          background-effect = {
            blur = false;
            xray = false;
          };
        };
      }
    ];
  };

  # 既定の app は、それぞれの Program が書く。text console には、これを
  # 読む desktop がない。
  xdg.mimeApps.enable = true;
}
