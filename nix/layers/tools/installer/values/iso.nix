# 構成 1 つ（`target`）を入れる ISO の、NixOS の system。nixpkgs の最小の
# install 用の media で、1 つ目の terminal で script（`script.nix`）を動かす。
{
  lib,
  config,
  nixpkgs,
}:
let
  inherit (config.layers.tools.installer.values) script;
in
{
  layers.tools.installer.values.iso =
    {
      system,
      source,
      host,
      target,
      primaryAccount,
      facterRelativePath,
      extraModules ? [ ],
    }:
    nixpkgs.lib.nixosSystem {
      inherit system;
      modules = [
        (nixpkgs + "/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix")
        (
          { pkgs, ... }:
          let
            installer = script pkgs {
              inherit
                host
                target
                primaryAccount
                source
                facterRelativePath
                ;
              efiArch = lib.toUpper pkgs.stdenv.hostPlatform.efiArch;
            };
          in
          {
            networking.hostName = "dotfiles-installer";
            nix.settings.experimental-features = [
              "nix-command"
              "flakes"
            ];
            isoImage = {
              edition = lib.mkForce "dotfiles-${host}";
              volumeID = "DOTFILES_INSTALLER";
              storeContents = [ source ];
            };

            services.getty.autologinUser = lib.mkForce "root";
            systemd.services = {
              "getty@tty1".enable = false;
              # install が失敗したときに、調べるための terminal。
              "getty@tty2".wantedBy = [ "multi-user.target" ];
              # Wi-Fi は installer が尋ねるので、先に接続を待たない。
              NetworkManager-wait-online.enable = false;
              dotfiles-installer = {
                # kernel の console に出る。その font には日本語の文字が
                # ないので、英語で書く。
                description = "Install dotfiles for ${host}";
                wantedBy = [ "multi-user.target" ];
                wants = [ "NetworkManager.service" ];
                after = [ "NetworkManager.service" ];
                conflicts = [ "getty@tty1.service" ];
                serviceConfig = {
                  Type = "oneshot";
                  # 最初の device の検出と、有線の自動接続が落ち着いてから、
                  # 入力を求める。時間切れになっても、network なしで
                  # install できる。
                  ExecStartPre = "-${lib.getExe' pkgs.networkmanager "nm-online"} --wait-for-startup --quiet --timeout 30";
                  ExecStart = toString installer;
                  # password などの file を、ほかの利用者に読ませない。
                  UMask = "0077";
                  StandardInput = "tty-force";
                  StandardOutput = "tty";
                  StandardError = "tty";
                  TTYPath = "/dev/tty1";
                  TTYReset = true;
                  TTYVHangup = true;
                };
              };
            };
          }
        )
      ]
      ++ extraModules;
    };
}
