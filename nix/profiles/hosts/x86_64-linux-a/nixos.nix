{
  dotfiles = {
    programs = {
      hazkey = {
        enable = true;
      };
      iio-niri = {
        monitor = "eDP-1";
        pollingSensorName = "accel_3d";
      };
    };
    base = {
      boot = {
        performanceTuning = {
          enable = true;
        };
      };
    };
  };
}
