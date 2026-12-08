{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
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
    default = {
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
    description = "Settings written to geonkick/config.json.";
  };

  implementation = {
    home.packages = [ pkgs.geonkick ];
    xdg.configFile."geonkick/config.json".source = format.generate "geonkick-config.json" cfg.settings;
  };
}
