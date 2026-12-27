# Git。Home の account を使う本人の名前で使う。どのリポジトリでも無視する
# file も、ここで決める。
{
  layers.programs.git.home =
    { config, lib, ... }:
    let
      inherit (config.dotfiles.base) identity users;
      inherit (users.accounts.${identity.account}) person;
    in
    {
      config = lib.mkIf config.dotfiles.programs.git.active {
        programs.git = {
          enable = true;
          # editor は VISUAL で決まる。VISUAL は、Program の emacs が
          # 設定する。
          settings = {
            init.defaultBranch = "main";
            pull = {
              rebase = false;
              ff = "only";
            };
            user = lib.mkIf (person != null) { inherit (person) name email; };
          };
          ignores = [
            ".direnv/"
            ".serena/"
            ".DS_Store"
            "dist-newstyle/"
            ".agent-shell/"
          ];
        };
      };
    };
}
