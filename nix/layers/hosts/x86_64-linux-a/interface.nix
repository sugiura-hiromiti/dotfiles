{
  layers.hosts.x86_64-linux-a.interface = {
    system = "x86_64-linux";
    targets = [
      "home"
      "nixos"
    ];
    accounts = [ "a" ];
    deployments = [ "native" ];
    runtime = {
      themes = [
        "dark"
        "light"
      ];
      sessions = [
        "gui"
        "tty"
      ];
    };
  };
}
