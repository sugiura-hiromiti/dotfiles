{
  lib,
  nix-agent,
}:
let
  resolveProfiles = import ../lib/resolve-profiles.nix { inherit lib; };
  profileModules =
    target: config:
    resolveProfiles {
      inherit target;
      inherit (config) host;
    };
  # Sets what the assembly decides for each configuration. The name of the
  # configuration and its runtime context go in the entry of the base unit
  # `identity` (`nix/layers/base/identity/`, docs/flake-modules.md 3). The
  # locations in the home directory
  # (`nix/modules/shared/base/paths.nix`) are in that of a Home's account, or
  # of a system's primary account.
  runtimeModule =
    config:
    let
      home = (config.account or config.primaryAccount).homeDirectory;
      runtime = {
        inherit (config) theme session;
      };
    in
    {
      dotfiles = {
        base.identity = {
          name = config.configName;
          inherit runtime;
        };
        paths = {
          repository = "${home}/dotfiles";
          downloads = "${home}/Downloads";
        };
      };
    };
  commonSpecialArgs =
    config:
    {
      inherit (config)
        accounts
        configName
        host
        hostName
        system
        systemTargetKind
        os
        targetHost
        ;
    }
    // lib.optionalAttrs (config ? account) {
      inherit (config) account;
    }
    // lib.optionalAttrs (config ? accountName) {
      inherit (config) accountName;
    };
  systemSpecialArgs =
    config:
    commonSpecialArgs config
    // {
      nixAgentPackage = nix-agent.packages.${config.system}.default;
    };
in
{
  inherit
    profileModules
    runtimeModule
    commonSpecialArgs
    systemSpecialArgs
    ;
}
