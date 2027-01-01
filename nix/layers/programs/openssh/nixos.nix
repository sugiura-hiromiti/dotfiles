# SSH の server。
{ config, ... }:
{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "no";
      KbdInteractiveAuthentication = false;
    };
  };
  preservation.preserveAt."/persist".files = map (key: {
    file = key.path;
    how = "symlink";
    configureParent = true;
  }) config.services.openssh.hostKeys;
}
