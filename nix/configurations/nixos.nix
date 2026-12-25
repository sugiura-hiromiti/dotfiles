{
  lib,
  nixpkgs,
  nix-hazkey,
  fcitx-virtualkeyboard-adapter,
  home-manager,
  home,
  mkHomeTargetConfig,
  profileModules,
  runtimeModule,
  commonSpecialArgs,
  layerModules,
}:
let
  nixosProfileModule = config: {
    dotfiles.base = {
      networking.hostName = lib.mkDefault config.hostName;
      users.accounts = lib.mkDefault (
        lib.mapAttrs (_: account: {
          description = account.description or null;
          extraGroups = account.extraGroups or [ ];
          authorizedKeys = account.authorizedKeys or [ ];
          inherit (account) uid homeDirectory;
        }) config.accounts.users
      );
    };
  };
  homeManagerModule =
    config:
    let
      homeAccountNames = lib.optionals (lib.elem "home" config.targets) (
        lib.filter (
          accountName: lib.elem "home" config.accounts.users.${accountName}.targets
        ) config.accountNames
      );
      homeConfigFor = accountName: mkHomeTargetConfig config accountName;
    in
    {
      home-manager = {
        users = lib.genAttrs homeAccountNames (
          accountName:
          let
            homeConfig = homeConfigFor accountName;
          in
          {
            imports = home.modulesFor homeConfig;
            _module = {
              args = home.specialArgsFor homeConfig;
            };
            nixpkgs = {
              inherit (home) overlays;
            };
          }
        );
      };
    };
  # Writes the facts of the Host that the moved Programs read in their
  # entries, until the Hosts move (docs/flake-modules.md 5): the accounts of
  # the Host.
  hostFactsModule = config: {
    dotfiles.programs.noctalia-greeter.accounts = config.accounts;
    dotfiles.programs.nix-agent.accounts = config.accounts;
  };
  modulesFor =
    config:
    [
      (import ./nixos-bootstrap.nix { hostConfig = config; })
      home-manager.nixosModules.home-manager
      (nixosProfileModule config)
      (homeManagerModule config)
      ../nixos/configuration.nix
      (runtimeModule config)
      (hostFactsModule config)
      (import ./system-identity.nix { targetConfig = config; })
    ]
    ++ layerModules "nixos"
    ++ profileModules "nixos" config
    ++ config.deployment.modules
    ++ [
      nix-hazkey.nixosModules.hazkey
    ];
in
{
  inherit modulesFor;
  build =
    config:
    nixpkgs.lib.nixosSystem {
      inherit (config) system;
      specialArgs = commonSpecialArgs config // {
        virtualKeyboardAdapter = fcitx-virtualkeyboard-adapter.packages.${config.system}.default;
      };
      modules = modulesFor config;
    };
}
