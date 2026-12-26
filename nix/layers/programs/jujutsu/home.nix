# Jujutsu, the version control system, as the person who uses the account of
# the Home.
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
          # The editor comes from VISUAL, which the emacs Program sets.
          settings.user = lib.mkIf (person != null) { inherit (person) name email; };
        };
      };
    };
}
