{
  lib,
  nix,
  nix-agent,
}:
let
  resolveProfiles = import ../lib/resolve-profiles.nix { inherit lib; };
  profileModules =
    target: config:
    resolveProfiles {
      inherit target;
      inherit (config)
        system
        os
        host
        variantProfiles
        ;
    };
  # Sets the runtime context of a configuration (`nix/modules/shared/runtime.nix`).
  runtimeModule = config: {
    dotfiles.runtime = {
      inherit (config) theme session;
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
      nixPackage = nix.packages.${config.system}.default;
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
