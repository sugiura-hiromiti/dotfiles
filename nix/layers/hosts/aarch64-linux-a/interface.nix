{
  system = "aarch64-linux";
  hostName = "nixos";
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
}
