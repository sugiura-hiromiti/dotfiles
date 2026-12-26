let
  inherit (import ../../../library/people.nix) library;
in
{
  system = "aarch64-darwin";
  deployments.native.modules = [ ];
  defaultDeployment = "native";
  accounts = {
    primary = "a";
    users = {
      a = {
        person = library.people.sugiura-hiromiti;
        uid = 501;
      };
    };
  };
  targets = [
    "home"
    "darwin"
  ];
  runtime = {
    themes = [
      "dark"
      "light"
    ];
    sessions = [ "gui" ];
    targetAxes = {
      theme = true;
      session = false;
    };
  };
}
