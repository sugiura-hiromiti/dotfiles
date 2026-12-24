{
  lib,
  nix-darwin,
  catppuccin,
  profileModules,
  runtimeModule,
  systemSpecialArgs,
  layerModules,
}:
let
  darwinProfileModule = config: {
    dotfiles = {
      base.core.primaryUser = lib.mkDefault config.primaryAccountName;
      darwin.users.accounts = lib.mkDefault (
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
    ++ config.deployment.modules
    ++ [
      catppuccin.darwinModules.catppuccin
    ];
in
{
  inherit modulesFor;
  build =
    config:
    nix-darwin.lib.darwinSystem {
      inherit (config) system;
      specialArgs = systemSpecialArgs config;
      modules = modulesFor config;
    };
}
