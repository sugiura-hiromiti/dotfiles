let
  inherit (import ../../../library/people.nix) library;
in
{
  system = "x86_64-linux";
  hostName = "thinkpad-x12";
  deployments = [ "native" ];
  defaultDeployment = "native";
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
