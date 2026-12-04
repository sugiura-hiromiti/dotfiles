{
  dotfiles = {
    programs = {
      hazkey = {
        enable = true;
      };
    };
    features = {
      autoRotation = {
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
