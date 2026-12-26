{ lib }:
let
  resolveProfiles = import ../lib/resolve-profiles.nix { inherit lib; };
  profileModules =
    target: config:
    resolveProfiles {
      inherit target;
      inherit (config) host;
    };
  # Writes the values that tell a configuration apart, in the entry of the base
  # unit `identity` (`nix/layers/base/identity/`, docs/flake-modules.md 3).
  identityModule = config: {
    dotfiles.base.identity = {
      name = config.configName;
      inherit (config) host;
      deployment = if config ? account then null else config.deploymentName;
      account = config.accountName or config.primaryAccountName;
      inherit (config) targets;
      runtime = {
        inherit (config) theme session;
      };
    };
  };
in
{
  inherit
    profileModules
    identityModule
    ;
}
