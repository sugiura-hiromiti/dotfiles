{
  layers.programs.starship.home = {
    programs.starship = {
      enable = true;
      settings = {
        vcs = {
          order = [
            "jj"
            "git"
          ];
        };
        battery = {
          display = [
            { threshold = 20; }
          ];
        };
      };
      enableNushellIntegration = true;
    };
  };
}
