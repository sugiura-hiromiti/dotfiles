{
  system = "aarch64-darwin";
  targets = [ "darwin" ];
  deployments = [
    "first"
    "second"
  ];
  accounts = {
    primary = "admin";
    users.admin.uid = 501;
  };
}
