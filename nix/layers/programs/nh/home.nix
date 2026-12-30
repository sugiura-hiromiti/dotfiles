# Nix の操作を助ける nh。
{
  layers.programs.nh.home = {
    programs.nh = {
      enable = true;
      clean.enable = true;
    };
  };
}
