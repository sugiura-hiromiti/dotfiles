# Geonkick, the drum synthesizer, with its settings and its presets folder.
{ config, ... }:
let
  inherit (config.library.settings) defaults;
in
{
  layers.programs.geonkick.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.geonkick;
      format = pkgs.formats.json { };
      presetsPath = "${config.home.homeDirectory}/.local/share/geonkick/presets";
    in
    {
      options.dotfiles.programs.geonkick.settings = lib.mkOption {
        inherit (format) type;
        default = { };
        description = "Settings written to geonkick/config.json, merged with the ones that this Program defines.";
      };

      config = lib.mkIf config.dotfiles.programs.geonkick.active {
        dotfiles.programs.geonkick.settings = defaults {
          scaleFactor = 1.5;
          midiChannel = -1;
          midiChannelForced = false;
          showSidebar = true;
          bookmarkedPaths = [
            {
              name = "Presets Folders";
              paths = [ presetsPath ];
            }
          ];
          presetCurrentPath = "/";
          sampleCurrentPath = presetsPath;
          exportFormat = "flac24";
          exportNumberOfChannels = 1;
          bezierMode = false;
        };

        home.packages = [ pkgs.geonkick ];
        xdg.configFile."geonkick/config.json".source = format.generate "geonkick-config.json" cfg.settings;
      };
    };
}
