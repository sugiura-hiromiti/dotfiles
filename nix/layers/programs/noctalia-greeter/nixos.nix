# display manager の Noctalia greeter。
{
  config,
  identity,
  lib,
  ...
}:
let
  inherit (config.services.greetd.settings.default_session) user;
in
{
  services.displayManager.noctalia-greeter = {
    enable = true;
    passwordlessSyncUsers = [ identity.account ];
    settings = {
      session.default = config.services.displayManager.sessionData.autologinSession;
      keyboard.layout = "us";
    };
  };

  preservation.preserveAt."/persist".directories = [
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
}
