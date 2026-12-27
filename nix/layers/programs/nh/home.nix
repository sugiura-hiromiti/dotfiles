# Nix の操作を助ける nh。Home の garbage collection もする。
{
  layers.programs.nh.home = {
    programs.nh = {
      enable = true;
      clean.enable = true;
    };
  };
}
