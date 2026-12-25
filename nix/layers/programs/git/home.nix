# Git, as the user of the account of the Home, with its includes, and the files
# that every repository ignores.
{
  layers.programs.git.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.git;
      gitAccount = cfg.account.git or { };
      userSettings =
        lib.optionalAttrs (gitAccount ? name) {
          inherit (gitAccount) name;
        }
        // lib.optionalAttrs (gitAccount ? email) {
          inherit (gitAccount) email;
        };
    in
    {
      options.dotfiles.programs.git.account = lib.mkOption {
        type = lib.types.attrs;
        default = { };
        description = ''
          The account of the Home, from its Host, whose `git` gives the
          `name` and the `email` of the user and the `includes`. Until the
          Hosts move, the Home assembly writes it.
        '';
      };

      config = lib.mkIf cfg.active {
        programs.git = {
          enable = true;
          # The editor comes from VISUAL, which the emacs Program sets.
          settings = {
            init.defaultBranch = "main";
            pull = {
              rebase = false;
              ff = "only";
            };
          }
          // lib.optionalAttrs (userSettings != { }) { user = userSettings; };
          includes = gitAccount.includes or [ ];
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
