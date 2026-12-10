{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  inherit (import ../../../../lib/settings.nix { inherit lib; }) defaults;
  cfg = config.dotfiles.programs.geonkick;
  format = pkgs.formats.json { };
  presetsPath = "${config.home.homeDirectory}/.local/share/geonkick/presets";
in
mkProgram {
  inherit config;
  name = "geonkick";
  description = "Geonkick with the repository-managed configuration";
  platforms = [ "linux" ];

  options.settings = lib.mkOption {
    inherit (format) type;
    default = { };
    description = "Settings written to geonkick/config.json, merged with the ones that this Program defines.";
  };

  implementation = {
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
}
