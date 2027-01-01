# media player の mpv。
{
  config,
  lib,
  pkgs,
  layers,
  ...
}:
let
  inherit (layers.programs.mpv.values) mimeTypes;
  desktopId = "mpv.desktop";
in
{
  xdg.mimeApps = {
    defaultApplications = lib.genAttrs (lib.concatLists (lib.attrValues mimeTypes)) (_: desktopId);
    # mpv.desktop は、画像を宣言していない。
    associations.added = lib.genAttrs mimeTypes.image (_: desktopId);
  };
  # macOS は、種類ごとに利用者に確かめることがあるので、mpv で開く形式だけを
  # 挙げる。public.movie のような広い type の既定は、おそらく、これらの形式には
  # 及ばない。
  dotfiles.programs.duti.types = lib.genAttrs [
    ".mp4"
    ".mov"
    ".m4v"
    ".mp3"
    ".m4a"
    ".wav"
  ] (_: "${config.programs.mpv.finalPackage}/Applications/mpv.app");

  programs.mpv = {
    enable = true;
    config = {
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
  };

  # Darwin では試していない。
  home.checks = lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    # mpv は、知らない option があっても、無視して起動する。だから、
    # 生成した file を一度読ませて、エラーが出ないことを確かめる。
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

    # 関連付けが名指す desktop entry が、package にあることを確かめる。
    (pkgs.runCommandLocal "mpv-desktop-entry-check" { } ''
      entry=${config.programs.mpv.finalPackage}/share/applications/${desktopId}
      if [ ! -f "$entry" ]; then
        echo "$entry がない。mpv の関連付けは、${desktopId} を名指している。" >&2
        exit 1
      fi
      touch "$out"
    '')
  ];
}
