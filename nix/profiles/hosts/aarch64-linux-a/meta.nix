let
  inherit (import ../../../library/people.nix) library;
in
{
  system = "aarch64-linux";
  hostName = "nixos";
  deployments.parallels.modules = [ ];
  deployments.qemu.modules = [ ./deployments/qemu/nixos.nix ];
  defaultDeployment = "parallels";
  accounts = {
    primary = "a";
    users = {
      a = {
        person = library.people.sugiura-hiromiti;
        uid = 1000;
        extraGroups = [
          "networkmanager"
          "wheel"
          "inputs"
        ];
        authorizedKeys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM8t5TzxjrjRbwyCUZLKrYAK8Yl1g5qmolDF/cHUq0ro android"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID/SVDZ/Jc53n3NbfQMadDpq5cmtRvjBzLXrVE8NzW1m ios"
        ];
      };
    };
  };
  targets = [
    "home"
    "nixos"
  ];
  runtime = {
    themes = [
      "dark"
      "light"
    ];
    sessions = [
      "gui"
      "tty"
    ];
    targetAxes = {
      theme = true;
      session = true;
    };
  };
}
