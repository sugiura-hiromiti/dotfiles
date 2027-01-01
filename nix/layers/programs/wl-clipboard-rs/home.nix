# Wayland の clipboard を command line から使う wl-clipboard-rs。
# command は、`wl-copy` と `wl-paste`。
{ lib, pkgs, ... }:
{
  home.packages = lib.optional pkgs.stdenv.hostPlatform.isLinux pkgs.wl-clipboard-rs;
}
