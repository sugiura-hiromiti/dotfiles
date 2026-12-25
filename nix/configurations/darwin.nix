{
  lib,
  nix-darwin,
  profileModules,
  runtimeModule,
  commonSpecialArgs,
  layerModules,
}:
let
  darwinProfileModule = config: {
    dotfiles.base = {
      core.primaryUser = lib.mkDefault config.primaryAccountName;
      users.accounts = lib.mkDefault (
        lib.mapAttrs (_: account: {
          uid = account.uid or null;
          inherit (account) homeDirectory;
        }) config.accounts.users
      );
    };
  };
  modulesFor =
    config:
    [
      (darwinProfileModule config)
      ../nix-darwin
      (runtimeModule config)
      (import ./system-identity.nix { targetConfig = config; })
    ]
    ++ layerModules "darwin"
    ++ profileModules "darwin" config
    ++ config.deployment.modules;
in
{
  inherit modulesFor;
  build =
    config:
    nix-darwin.lib.darwinSystem {
      inherit (config) system;
      specialArgs = commonSpecialArgs config;
      modules = modulesFor config;
    };
}
