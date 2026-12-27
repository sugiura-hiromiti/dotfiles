{ config, ... }:
let
  inherit (config.layers.hosts.x86_64-linux-a.values) display;
  person = config.library.people.sugiura-hiromiti;
in
{
  layers.hosts.x86_64-linux-a.home.dotfiles = {
    features = {
      media.graphics.krita.enable = true;
      noctalia-shell.ddc.enable = true;
    };
    programs = {
      # SKK は、Hazkey（`nixos.nix`）と並べて使う。
      libskk.enable = true;
      niri.absoluteInputOutput = display;
      noctalia.settings.bar.main.monitor.${display} = {
        auto_hide = false;
        smart_auto_hide = false;
      };
      ssh = { inherit (person.ssh) includes settings; };
    };
    base.users.accounts.a.person = { inherit (person) name email; };
  };
}
