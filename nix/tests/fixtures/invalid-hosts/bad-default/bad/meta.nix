{
  system = "aarch64-linux";
  targets = [ "nixos" ];
  deployments = [ "vm" ];
  defaultDeployment = "missing";
  accounts = {
    primary = "admin";
    users.admin.uid = 1000;
  };
}
