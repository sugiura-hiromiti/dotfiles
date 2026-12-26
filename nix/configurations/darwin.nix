{
  lib,
  nix-darwin,
  profileModules,
  identityModule,
  layerModules,
}:
let
  darwinProfileModule = config: {
    dotfiles.base.users.accounts = lib.mapAttrs (_: account: {
      inherit (account) uid;
    }) config.accounts.users;
  };
  modulesFor =
    config:
    [
      (darwinProfileModule config)
      (identityModule config)
    ]
    ++ layerModules { class = "darwin"; }
    ++ profileModules "darwin" config;
in
{
  build =
    config:
    nix-darwin.lib.darwinSystem {
      inherit (config) system;
      modules = modulesFor config;
    };
}
