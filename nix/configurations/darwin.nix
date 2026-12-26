{
  lib,
  nix-darwin,
  profileModules,
  identityModule,
  layerModules,
}:
let
  darwinProfileModule = config: {
    dotfiles.base.users.accounts = lib.mkDefault (
      lib.mapAttrs (_: account: {
        uid = account.uid or null;
        inherit (account) homeDirectory;
      }) config.accounts.users
    );
  };
  modulesFor =
    config:
    [
      (darwinProfileModule config)
      (identityModule config)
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
      modules = modulesFor config;
    };
}
