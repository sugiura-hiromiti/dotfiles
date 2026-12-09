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
    nixos = {
      boot = {
        performanceTuning = {
          enable = true;
        };
      };
    };
  };
}
