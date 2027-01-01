{
  config,
  identity,
  pkgs,
  ...
}:
{
  users.users.${identity.account}.shell = "${
    config.users.users.${identity.account}.home
  }/.nix-profile/bin/nu";
  environment = {
    shells = [ pkgs.nushell ];
    systemPackages = [ pkgs.nushell ];
  };
}
