# directory の間を素早く移る zoxide。
{
  layers.programs.zoxide.home = {
    programs.zoxide = {
      enable = true;
      enableNushellIntegration = true;
    };
  };
}
