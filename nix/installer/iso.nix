{
  nixpkgs,
  system,
  source,
  host,
  target,
  primaryAccount,
  facterRelativePath,
  extraModules ? [ ],
}:
let
  layout = import ../lib/storage-layout.nix { inherit (nixpkgs) lib; };
in
nixpkgs.lib.nixosSystem {
  inherit system;
  modules = [
    (nixpkgs + "/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix")
    (
      { lib, pkgs, ... }:
      let
        installer = (import ./script.nix { inherit lib pkgs; }) {
          inherit
            host
            target
            primaryAccount
            source
            facterRelativePath
            layout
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
          "getty@tty2".wantedBy = [ "multi-user.target" ];
          NetworkManager-wait-online.enable = false;
          dotfiles-installer = {
            description = "Install dotfiles for ${host}";
            wantedBy = [ "multi-user.target" ];
            wants = [ "NetworkManager.service" ];
            after = [ "NetworkManager.service" ];
            conflicts = [ "getty@tty1.service" ];
            serviceConfig = {
              Type = "oneshot";
              # Settle initial device discovery and wired autoconnection before
              # prompting. A timeout still permits an offline installation.
              ExecStartPre = "-${lib.getExe' pkgs.networkmanager "nm-online"} --wait-for-startup --quiet --timeout 30";
              ExecStart = toString installer;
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
}
