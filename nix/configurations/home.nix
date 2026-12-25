{
  nixpkgs,
  glide,
  nur,
  home-manager,
  nix-index-database,
  mcp-servers-nix,
  i-have-adhd,
  interview-me,
  urd,
  profileModules,
  runtimeModule,
  commonSpecialArgs,
  layerModules,
}:
let
  commonOverlays = [
    nur.overlays.default
  ];
  pkgsFor =
    system:
    import nixpkgs {
      inherit system;
      overlays = commonOverlays;
    };
  specialArgsFor =
    config:
    commonSpecialArgs config
    // {
      iHaveAdhdSkill = i-have-adhd.outPath;
      interviewMeSkill = interview-me.outPath;
      urdSkill = urd.outPath;
      mcpServerPackages = mcp-servers-nix.packages.${config.system};
    };
  # Writes the facts of the Host that the moved Programs read in their
  # entries, until the Hosts move (docs/flake-modules.md 5): the account of
  # the Home and the system configuration of its Host.
  hostFactsModule = config: {
    dotfiles.programs.ssh.account = config.account;
    dotfiles.programs.nushell.systemTargetKind = config.systemTargetKind;
  };
  modulesFor =
    config:
    [
      ../home
      (runtimeModule config)
      (hostFactsModule config)
    ]
    ++ layerModules "home"
    ++ profileModules "home" config
    ++ [
      nix-index-database.homeModules.default
      mcp-servers-nix.homeManagerModules.default
      glide.homeModules.default
    ];
  build =
    config:
    home-manager.lib.homeManagerConfiguration {
      pkgs = pkgsFor config.system;
      extraSpecialArgs = specialArgsFor config;
      modules = modulesFor config;
    };
in
{
  overlays = commonOverlays;
  inherit
    build
    modulesFor
    pkgsFor
    specialArgsFor
    ;
}
