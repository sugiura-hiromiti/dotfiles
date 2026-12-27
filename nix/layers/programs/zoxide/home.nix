# directory の間を素早く移る zoxide と、Nushell との連携。
{
  layers.programs.zoxide.home = {
    programs.zoxide = {
      enable = true;
      enableNushellIntegration = true;
    };
  };
}
