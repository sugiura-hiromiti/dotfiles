# Jujutsu, the version control system, as the user of the account of the Home:
# its `jujutsu`, or else its `git`.
{
  layers.programs.jujutsu.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.jujutsu;
      jujutsuAccount = cfg.account.jujutsu or cfg.account.git or { };
      userSettings =
        lib.optionalAttrs (jujutsuAccount ? name) {
          inherit (jujutsuAccount) name;
        }
        // lib.optionalAttrs (jujutsuAccount ? email) {
          inherit (jujutsuAccount) email;
        };
    in
    {
      options.dotfiles.programs.jujutsu.account = lib.mkOption {
        type = lib.types.attrs;
        default = { };
        description = ''
          The account of the Home, from its Host, whose `jujutsu`, or else
          its `git`, gives the `name` and the `email` of the user. Until the
          Hosts move, the Home assembly writes it.
        '';
      };

      config = lib.mkIf cfg.active {
        programs.jujutsu = {
          enable = true;
          # The editor comes from VISUAL, which the emacs Program sets.
          settings = lib.optionalAttrs (userSettings != { }) { user = userSettings; };
        };
      };
    };
}
