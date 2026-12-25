# mpv, the media player: its settings, and the handler of video and audio that
# it is, whether or not it is selected, with the MIME types of `values.nix` on
# Linux and the file types of macOS.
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
      # The desktop entry that the package of mpv installs.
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
            # Only the formats to open in mpv, because macOS may ask the user to
            # confirm each of them. A general type such as public.movie is not among
            # them: its default probably does not reach the types of these formats.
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
          # mpv.desktop does not declare images, so desktops list mpv for them only
          # through mimeapps.list. A text console has no desktop that reads it.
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

          # Darwin does not have the checks, because they were only tried on Linux.
          home.checks = lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            # mpv ignores an option that it does not know and still starts, so one
            # run has to read the generated file without an error. The run also
            # shows that the main program exists.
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

            # Default and added associations name the desktop entry, which the
            # installed package has to provide.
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
