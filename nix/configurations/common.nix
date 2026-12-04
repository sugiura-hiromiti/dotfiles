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
  # Sets what the assembly decides for each configuration: the runtime context
  # (`nix/modules/shared/runtime.nix`) and the repository location
  # (`nix/modules/shared/base/paths.nix`). The repository is in the home
  # directory of a Home's account, or of a system's primary account.
  runtimeModule = config: {
    dotfiles = {
      runtime = {
        inherit (config) theme session;
      };
      paths.repository = "${(config.account or config.primaryAccount).homeDirectory}/dotfiles";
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
