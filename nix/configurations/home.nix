{
  nixpkgs,
  glide,
  nur,
  home-manager,
  reaper-flake,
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
      reaperFlake = reaper-flake;
      iHaveAdhdSkill = i-have-adhd.outPath;
      interviewMeSkill = interview-me.outPath;
      urdSkill = urd.outPath;
      mcpServerPackages = mcp-servers-nix.packages.${config.system};
    };
  # Writes the facts of the Host that the moved Programs read in their
  # entries, until the Hosts move (docs/flake-modules.md 5): the account of
  # the Home.
  hostFactsModule = config: {
    dotfiles.programs.ssh.account = config.account;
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
      reaper-flake.homeModules.reaper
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
