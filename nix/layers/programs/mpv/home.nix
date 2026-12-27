# media player の mpv と、その設定。選ばれていなくても、video と audio の
# handler として登録する。開くものは、Linux では `values.nix` の
# MIME type で、macOS では file の種類で挙げる。
{ config, ... }:
let
  inherit (config.library.settings) defaults;
  inherit (config.layers.programs.mpv.values) mimeTypes;
in
{
  layers.programs.mpv.home =
    {
      config,
      lib,
      options,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.mpv;
      # mpv の package が入れる desktop entry。
      desktopId = "mpv.desktop";
    in
    {
      options.dotfiles.programs.mpv.settings = lib.mkOption {
        inherit (options.programs.mpv.config) type;
        default = { };
        description = "mpv settings written to mpv.conf, merged with the ones that this Program defines.";
      };

      config = lib.mkMerge [
        {
          dotfiles.base.providers.handler.mpv = {
            linux = {
              inherit desktopId mimeTypes;
            };
            # macOS は、種類ごとに利用者に確かめることがあるので、
            # mpv で開く形式だけを挙げる。public.movie のような広い type は
            # 入れない。その既定は、おそらく、これらの形式の type には
            # 及ばない。
            darwin = {
              app = "${config.programs.mpv.finalPackage}/Applications/mpv.app";
              types = {
                video = [
                  ".mp4"
                  ".mov"
                  ".m4v"
                ];
                audio = [
                  ".mp3"
                  ".m4a"
                  ".wav"
                ];
              };
            };
          };
        }
        (lib.mkIf config.dotfiles.programs.mpv.active {
          # mpv.desktop は画像を宣言していないので、desktop が画像を開く
          # app として mpv を挙げるのは、mimeapps.list を通してだけ。
          # text console には、それを読む desktop がない。
          dotfiles.base.mime-apps.addedAssociations = lib.mkIf (
            pkgs.stdenv.hostPlatform.isLinux && config.dotfiles.base.identity.runtime.session == "gui"
          ) (lib.genAttrs mimeTypes.image (_: desktopId));

          dotfiles.programs.mpv.settings = defaults {
            ytdl = true;
            ytdl-format = "best";
            hwdec = "auto-safe";
            force-window = "yes";
            save-position-on-quit = "yes";
            keepaspect-window = "yes";
            auto-window-resize = "yes";
            autofit-larger = "30%x30%";
            vo = "gpu-next";
            gpu-api = "auto";
            scale = "spline36";
            cscale = "spline36";
            dscale = "mitchell";
            deband = "yes";
            deband-iterations = 1;
            deband-threshold = 48;
            deband-range = 16;
            dither-depth = "auto";
          };

          programs.mpv = {
            enable = true;
            config = cfg.settings;
          };

          # Linux でしか試していないので、Darwin には、これらの check を
          # 入れない。
          home.checks = lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            # mpv は、知らない option があっても、無視して起動する。
            # だから、生成した file を一度読ませて、エラーが出ないことを
            # 確かめる。main program があることも、これで分かる。
            (pkgs.runCommandLocal "mpv-conf-check" { } ''
              mkdir config
              cp ${config.xdg.configFile."mpv/mpv.conf".source} config/mpv.conf
              if ! ${lib.getExe config.programs.mpv.finalPackage} --config-dir="$PWD/config" \
                --idle=no --vo=null --ao=null --frames=1 av://lavfi:testsrc > mpv.log 2>&1 ||
                grep -q 'Error parsing option' mpv.log; then
                cat mpv.log
                exit 1
              fi
              touch "$out"
            '')

            # 既定の関連付けも、足した関連付けも、desktop entry を名指す。
            # 入れた package が、それを持っていなければならない。
            (pkgs.runCommandLocal "mpv-desktop-entry-check" { } ''
              entry=${config.programs.mpv.finalPackage}/share/applications/${desktopId}
              if [ ! -f "$entry" ]; then
                echo "$entry does not exist: the associations of mpv name ${desktopId}" >&2
                exit 1
              fi
              touch "$out"
            '')
          ];
        })
      ];
    };
}
