# installer のテストが使う、NixOS の構成の module。installer が当てにする
# 単位（`layers`）に、Host と、ほかの単位が決めるものを足す。
{
  lib,
  layers,
  # 機器の報告。
  report,
}:
lib.concatMap (unit: unit.options ++ unit.nixos) (lib.attrValues layers.programs)
++ lib.concatLists (lib.attrValues layers.base.nixos)
++ [
  (
    { modulesPath, ... }:
    {
      imports = [
        (modulesPath + "/profiles/minimal.nix")
        (modulesPath + "/profiles/qemu-guest.nix")
        (modulesPath + "/testing/test-instrumentation.nix")
      ];
      _module.args.identity = {
        host = "e2e";
        deployment = "qemu";
        account = "operator";
      };
      hardware.facter.reportPath = report;
      system.stateVersion = "26.05";
      networking.hostName = "installed-dotfiles";
      users = {
        users = {
          operator = {
            uid = 1441;
            group = "operators";
            home = "/srv/operator";
            extraGroups = [ "wheel" ];
          };
          root.initialHashedPassword = lib.mkForce null;
        };
        groups.operators.gid = 1442;
      };
      boot.loader = {
        systemd-boot.enable = true;
        efi.canTouchEfiVariables = false;
      };
      security.sudo = {
        enable = true;
        wheelNeedsPassword = true;
      };
      services.getty.autologinUser = lib.mkForce null;
      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        substituters = lib.mkForce [ ];
        connect-timeout = 1;
      };
    }
  )
]
