{
  system = "aarch64-linux";
  targets = [ "nixos" ];
  deployments = [ "vm" ];
  defaultDeployment = "vm";
  accounts = {
    primary = "admin";
    users.admin.uid = 1000;
  };
}
