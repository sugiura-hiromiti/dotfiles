# The Noctalia greeter, the display manager, which signs the primary account in
# without a password to sync its appearance, and keeps its state and that of
# AccountsService.
{
  layers.programs.noctalia-greeter.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.noctalia-greeter;
      inherit (config.services.greetd.settings.default_session) user;
    in
    {
      options.dotfiles.programs.noctalia-greeter = {
        accounts = lib.mkOption {
          type = lib.types.attrs;
          description = ''
            The accounts of the Host, whose `primary` names the account that
            the greeter signs in without a password. Until the Hosts move, the
            NixOS assembly writes it.
          '';
        };

        defaultSession = lib.mkOption {
          type = lib.types.str;
          example = "niri";
          description = "Name of the session entry that the greeter selects.";
        };
      };

      config = lib.mkIf cfg.active {
        services.displayManager.noctalia-greeter = {
          enable = true;
          passwordlessSyncUsers = [ cfg.accounts.primary ];
          settings = {
            session.default = cfg.defaultSession;
            keyboard.layout = "us";
          };
        };

        dotfiles.base.preservation.directories = [
          {
            directory = "/var/lib/noctalia-greeter";
            # Appearance sync rejects a root-owned state directory.
            inherit user;
            inherit (config.users.users.${user}) group;
            mode = "0750";
          }
        ]
        # The upstream module turns AccountsService on, which holds the avatar
        # that Noctalia gives it for the greeter.
        ++ lib.optional config.services.accounts-daemon.enable "/var/lib/AccountsService";
      };
    };
}
