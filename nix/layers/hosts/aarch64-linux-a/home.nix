{ config, ... }:
let
  person = config.library.people.sugiura-hiromiti;
in
{
  layers.hosts.aarch64-linux-a.home.dotfiles = {
    features.media.graphics.krita.enable = true;
    programs.ssh = { inherit (person.ssh) includes settings; };
    base.users.accounts.a.person = { inherit (person) name email; };
  };
}
