{ lib }:
let
  resolveProfiles = import ../lib/resolve-profiles.nix { inherit lib; };
  profileModules =
    target: config:
    resolveProfiles {
      inherit target;
      inherit (config) host;
    };
  # Sets what the assembly decides for each configuration. The values that tell
  # it apart go in the entry of the base unit `identity`
  # (`nix/layers/base/identity/`, docs/flake-modules.md 3). The home directory,
  # in the entry of the base unit `paths`, is that of a Home's account, or of a
  # system's primary account; the unit derives the locations in it.
  identityModule = config: {
    dotfiles.base = {
      identity = {
        name = config.configName;
        inherit (config) host;
        deployment = if config ? account then null else config.deploymentName;
        account = config.accountName or config.primaryAccountName;
        inherit (config) targets;
        runtime = {
          inherit (config) theme session;
        };
      };
      paths.homeDirectory = (config.account or config.primaryAccount).homeDirectory;
    };
  };
in
{
  inherit
    profileModules
    identityModule
    ;
}
