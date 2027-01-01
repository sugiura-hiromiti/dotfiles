{
  system = "x86_64-linux";
  hostName = "thinkpad-x12";
  targets = [
    "home"
    "nixos"
  ];
  accounts = [ "a" ];
  deployments = [ "native" ];
}
