# directory の間を素早く移る zoxide と、Nushell との連携。
{
  layers.programs.zoxide.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.zoxide.active {
        programs.zoxide = {
          enable = true;
          enableNushellIntegration = true;
        };
      };
    };
}
