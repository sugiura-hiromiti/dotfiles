# drum synthesizer の Geonkick。
{ config, pkgs, ... }:
let
  format = pkgs.formats.json { };
  presetsPath = "${config.xdg.dataHome}/geonkick/presets";
in
{
  home.packages = [ pkgs.geonkick ];
  xdg.configFile."geonkick/config.json".source = format.generate "geonkick-config.json" {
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
}
