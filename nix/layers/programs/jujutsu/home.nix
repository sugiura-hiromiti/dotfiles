# version control system の Jujutsu。Home の account を使う本人の名前で使う。
{
  layers.programs.jujutsu.home =
    { config, lib, ... }:
    let
      inherit (config.dotfiles.base) identity users;
      inherit (users.accounts.${identity.account}) person;
    in
    {
      config = lib.mkIf config.dotfiles.programs.jujutsu.active {
        programs.jujutsu = {
          enable = true;
          # editor は VISUAL で決まる。VISUAL は、Program の emacs が
          # 設定する。
          settings.user = lib.mkIf (person != null) { inherit (person) name email; };
        };
      };
    };
}
