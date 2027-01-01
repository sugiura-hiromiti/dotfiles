# version control system の Jujutsu。
{ config, ... }:
{
  programs.jujutsu = {
    enable = true;
    # editor は VISUAL で決まる。設定するのは、Program の emacs。
    settings.user = config.dotfiles.programs.git.person;
  };
}
