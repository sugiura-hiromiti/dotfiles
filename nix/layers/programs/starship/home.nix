# shell の prompt の Starship。
{
  layers.programs.starship.home = {
    programs.starship = {
      enable = true;
      settings.battery.display = [
        { threshold = 20; }
      ];
      enableNushellIntegration = true;
    };
  };
}
