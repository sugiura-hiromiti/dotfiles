# shell の prompt の Starship と、Nushell との連携。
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
