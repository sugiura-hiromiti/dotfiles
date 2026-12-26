{ lib, modulesPath, ... }:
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
      operator = {
        isNormalUser = true;
        uid = 1441;
        group = "operators";
        home = "/srv/operator";
        extraGroups = [ "wheel" ];
      };
      root.initialHashedPassword = lib.mkForce null;
    };
    groups.operators.gid = 1442;
  };
  dotfiles.base = {
    identity = {
      host = "e2e";
      deployment = "qemu";
      account = "operator";
    };
    paths = {
      repository = "/srv/operator/dotfiles";
      downloads = "/srv/operator/Downloads";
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
}
