{
  layers.hosts.aarch64-darwin-hiromichisugiura.interface = {
    system = "aarch64-darwin";
    targets = [
      "home"
      "darwin"
    ];
    accounts = [ "hiromichisugiura" ];
    deployments = [ "native" ];
    runtime.themes = [
      "dark"
      "light"
    ];
  };
}
