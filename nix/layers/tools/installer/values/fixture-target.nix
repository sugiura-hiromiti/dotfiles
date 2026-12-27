# The module of the NixOS configuration that the end-to-end test installs, over
# the base units that the installer relies on (`fixture.nix`).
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
      # The base unit `boot` sets these in a configuration of the flake.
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
          # The end-to-end test signs in and runs commands of a POSIX shell.
          shell = pkgs.bashInteractive;
        };
        # The fixture's units hold these units because preservation reads their
        # entries; the installed system runs none of their services.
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
