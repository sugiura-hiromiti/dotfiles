# display manager の Noctalia greeter。primary account は、
# 見た目を greeter に、password なしで同期できる。
# greeter と AccountsService の state は、起動をまたいで残す。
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
        description = "Name of the session entry that the greeter selects.";
      };

      config = lib.mkIf cfg.active {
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
        # 上流の module は、AccountsService を有効にする。greeter に見せる
        # avatar は、Noctalia がそこに渡す。
        ++ lib.optional config.services.accounts-daemon.enable "/var/lib/AccountsService";
      };
    };
}
