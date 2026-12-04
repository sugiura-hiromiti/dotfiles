{
  lib,
  nixpkgs,
  nix-hazkey,
  fcitx-virtualkeyboard-adapter,
  preservation,
  disko,
  catppuccin,
  nix-agent,
  home-manager,
  home,
  mkHomeTargetConfig,
  profileModules,
  runtimeModule,
  systemSpecialArgs,
}:
let
  nixosProfileModule = config: {
    dotfiles.nixos.users.accounts = lib.mkDefault (
      lib.mapAttrs (_: account: {
        description = account.description or null;
        extraGroups = account.extraGroups or [ ];
        authorizedKeys = account.authorizedKeys or [ ];
        inherit (account) uid;
        homeDirectory = account.homeDirectory or null;
      }) config.accounts.users
    );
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
  modulesFor =
    config:
    [
      (import ./nixos-bootstrap.nix {
        inherit disko preservation;
        hostConfig = config;
      })
      home-manager.nixosModules.home-manager
      (nixosProfileModule config)
      (homeManagerModule config)
      ../nixos/configuration.nix
      (runtimeModule config)
      (import ./system-identity.nix { targetConfig = config; })
    ]
    ++ lib.optional (config.system == "x86_64-linux") (
      import ../modules/nixos/programs/hazkey.nix { inherit nix-hazkey; }
    )
    ++ profileModules "nixos" config
    ++ config.deployment.modules
    ++ [
      catppuccin.nixosModules.catppuccin
      nix-agent.nixosModules.default
    ];
in
{
  inherit modulesFor;
  build =
    config:
    nixpkgs.lib.nixosSystem {
      inherit (config) system;
      specialArgs = systemSpecialArgs config // {
        virtualKeyboardAdapter = fcitx-virtualkeyboard-adapter.packages.${config.system}.default;
      };
      modules = modulesFor config;
    };
}
