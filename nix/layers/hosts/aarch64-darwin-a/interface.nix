{
  layers.hosts.aarch64-darwin-a.interface = {
    system = "aarch64-darwin";
    targets = [
      "home"
      "darwin"
    ];
    accounts = [ "a" ];
    deployments = [ "native" ];
    runtime.themes = [
      "dark"
      "light"
    ];
  };
}
