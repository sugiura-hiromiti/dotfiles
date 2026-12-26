{
  layers.hosts.aarch64-linux-a.interface = {
    system = "aarch64-linux";
    targets = [
      "home"
      "nixos"
    ];
    accounts = [ "a" ];
    deployments = [
      "parallels"
      "qemu"
    ];
    defaultDeployment = "parallels";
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
