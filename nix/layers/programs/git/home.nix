{ config, ... }:
{
  programs.git = {
    enable = true;
    # editor は VISUAL で決まる。設定するのは、Program の emacs。
    settings = {
      init.defaultBranch = "main";
      pull = {
        rebase = false;
        ff = "only";
      };
      user = config.dotfiles.programs.git.person;
    };
    ignores = [
      ".direnv/"
      ".serena/"
      ".DS_Store"
      "dist-newstyle/"
      ".agent-shell/"
    ];
  };
}
