# display manager の Noctalia greeter。
{
  layers.programs.noctalia-greeter.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.noctalia-greeter;
      inherit (config.services.greetd.settings.default_session) user;
    in
    {
      options.dotfiles.programs.noctalia-greeter.defaultSession = lib.mkOption {
        type = lib.types.str;
        example = "niri";
        description = "greeter が選んでおく session の名前。";
      };

      config = {
        services.displayManager.noctalia-greeter = {
          enable = true;
          passwordlessSyncUsers = [ config.dotfiles.base.identity.account ];
          settings = {
            session.default = cfg.defaultSession;
            keyboard.layout = "us";
          };
        };

        dotfiles.base.preservation.directories = [
          {
            directory = "/var/lib/noctalia-greeter";
            # 見た目の同期は、root が所有する state の directory を
            # 受け付けない。
            inherit user;
            inherit (config.users.users.${user}) group;
            mode = "0750";
          }
        ]
        # greeter に見せる avatar は、Noctalia が AccountsService に渡す。
        ++ lib.optional config.services.accounts-daemon.enable "/var/lib/AccountsService";
      };
    };
}
