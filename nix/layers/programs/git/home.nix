{
  layers.programs.git.home =
    { config, lib, ... }:
    let
      inherit (config.dotfiles.base) identity users;
      inherit (users.accounts.${identity.account}) person;
    in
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
}
