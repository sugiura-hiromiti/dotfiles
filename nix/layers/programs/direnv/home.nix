# directory ごとに環境変数を切り替える direnv。
{
  layers.programs.direnv.home = {
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      enableNushellIntegration = true;
    };
  };
}
