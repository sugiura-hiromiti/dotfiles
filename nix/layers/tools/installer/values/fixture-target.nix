# end-to-end のテストが入れる NixOS の構成の module。installer が当てにする
# base の単位（`fixture.nix`）に重ねる。
{
  layers.tools.installer.values.fixtureTarget =
    {
      lib,
      pkgs,
      modulesPath,
      ...
    }:
    {
      imports = [
        (modulesPath + "/profiles/minimal.nix")
        (modulesPath + "/profiles/qemu-guest.nix")
        (modulesPath + "/testing/test-instrumentation.nix")
      ];
      system.stateVersion = "26.05";
      networking.hostName = "installed-dotfiles";
      users = {
        users = {
          operator.group = "operators";
          root.initialHashedPassword = lib.mkForce null;
        };
        groups.operators.gid = 1442;
      };
      # flake の構成では、base の単位 `boot` が、これらを決める。
      boot.loader = {
        systemd-boot.enable = true;
        efi.canTouchEfiVariables = false;
      };
      dotfiles.base = {
        identity = {
          host = "e2e";
          deployment = "qemu";
          account = "operator";
        };
        users = {
          accounts.operator = {
            uid = 1441;
            homeDirectory = "/srv/operator";
            extraGroups = [ "wheel" ];
          };
          # end-to-end のテストは、login して、POSIX shell の command を
          # 実行する。
          shell = pkgs.bashInteractive;
        };
        # これらの単位が fixture にあるのは、preservation が、その entry を
        # 読むから。入れた system は、これらの service をどれも動かさない。
        hardware.enable = false;
        networking.enable = false;
        remote-access.enable = false;
      };
      security.sudo.enable = true;
      security.sudo.wheelNeedsPassword = true;
      services.getty.autologinUser = lib.mkForce null;
      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        substituters = lib.mkForce [ ];
        connect-timeout = 1;
      };
    };
}
