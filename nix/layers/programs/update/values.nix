# app の `update`（`nix/tools/update/`）は、動いている system のどの構成を
# rebuild するかを、この file で決める。
rec {
  # `/etc` からの path。
  identityPath = "dotfiles/identity.json";
  etc = identity: {
    ${identityPath}.text = builtins.toJSON { inherit (identity) host deployment; };
  };
}
