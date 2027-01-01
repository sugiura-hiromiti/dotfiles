# 絵を描く app の Krita。nixpkgs が build するのは Linux 用だけなので、Darwin では
# `darwin.nix` が Homebrew の cask で入れる。
{ lib, pkgs, ... }:
{
  home.packages = lib.optional pkgs.stdenv.hostPlatform.isLinux pkgs.krita;
}
