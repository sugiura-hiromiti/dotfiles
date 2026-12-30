# version control system の Jujutsu。
{
  layers.programs.jujutsu.home =
    { config, lib, ... }:
    let
      inherit (config.dotfiles.base) identity users;
      inherit (users.accounts.${identity.account}) person;
    in
    {
      programs.jujutsu = {
        enable = true;
        # editor は VISUAL で決まる。設定するのは、Program の emacs。
        settings.user = lib.mkIf (person != null) { inherit (person) name email; };
      };
    };
}
