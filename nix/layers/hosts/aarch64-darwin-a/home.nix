{ config, ... }:
let
  person = config.library.people.sugiura-hiromiti;
in
{
  layers.hosts.aarch64-darwin-a.home.dotfiles = {
    base.users.accounts.a.person = { inherit (person) name email; };
    programs.ssh = { inherit (person.ssh) includes settings; };
  };
}
