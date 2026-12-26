# Git, as the person who uses the account of the Home, and the files that every
# repository ignores.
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
          # The editor comes from VISUAL, which the emacs Program sets.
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
