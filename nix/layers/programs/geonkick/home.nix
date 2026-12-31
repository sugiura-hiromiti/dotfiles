# drum synthesizer の Geonkick。
{
  layers.programs.geonkick.home =
    { config, pkgs, ... }:
    let
      format = pkgs.formats.json { };
      presetsPath = "${config.dotfiles.base.paths.dataHome}/geonkick/presets";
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
    };
}
