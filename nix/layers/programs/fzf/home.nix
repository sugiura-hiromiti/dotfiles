# fzf, the fuzzy finder.
{
  layers.programs.fzf.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.fzf.active {
        programs.fzf.enable = true;
      };
    };
}
