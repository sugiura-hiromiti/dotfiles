{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  inherit (import ../../../../lib/settings.nix { inherit lib; }) defaults;
  cfg = config.dotfiles.programs.mpv;
  mimeTypes = import ./mime-types.nix;
in
mkProgram {
  inherit config;
  name = "mpv";
  description = "mpv media player";

  options = {
    settings = lib.mkOption {
      inherit (options.programs.mpv.config) type;
      default = { };
      description = "mpv settings written to mpv.conf, merged with the ones that this Program defines.";
    };
    package = lib.mkOption {
      type = lib.types.package;
      default = config.programs.mpv.finalPackage;
      defaultText = lib.literalExpression "config.programs.mpv.finalPackage";
      readOnly = true;
      description = "The installed mpv package, with its scripts.";
    };
  };

  always.dotfiles.handlerProviders.mpv = {
    desktopId = "mpv.desktop";
    inherit mimeTypes;
  };

  implementation = {
    # mpv.desktop does not declare images, so desktops list mpv for them only
    # through mimeapps.list. A text console has no desktop that reads it.
    dotfiles.mimeApps.addedAssociations = lib.mkIf (
      pkgs.stdenv.hostPlatform.isLinux && config.dotfiles.runtime.session == "gui"
    ) (lib.genAttrs mimeTypes.image (_: "mpv.desktop"));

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

    # mpv ignores an option that it does not know and still starts, so one run
    # has to read the generated file without an error. Darwin does not have the
    # check, because it was only tried on Linux.
    home.checks = lib.optional pkgs.stdenv.hostPlatform.isLinux (
      pkgs.runCommandLocal "mpv-conf-check" { } ''
        mkdir config
        cp ${config.xdg.configFile."mpv/mpv.conf".source} config/mpv.conf
        if ! ${lib.getExe config.programs.mpv.finalPackage} --config-dir="$PWD/config" \
          --idle=no --vo=null --ao=null --frames=1 av://lavfi:testsrc > mpv.log 2>&1 ||
          grep -q 'Error parsing option' mpv.log; then
          cat mpv.log
          exit 1
        fi
        touch "$out"
      ''
    );
  };
}
