{ identity, pkgs, ... }:
{
  users.users.${identity.account}.shell = pkgs.nushell;
  environment.shells = [
    pkgs.nushell
    "${pkgs.nushell}${pkgs.nushell.shellPath}"
  ];
}
