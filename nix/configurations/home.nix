{
  nixpkgs,
  home-manager,
  profileModules,
  identityModule,
  layerModules,
}:
let
  pkgsFor = system: import nixpkgs { inherit system; };
  # Writes the facts of the Host that the moved units read in their entries,
  # until the Hosts move (docs/flake-modules.md 5): the account of the Home.
  hostFactsModule = config: {
    dotfiles = {
      base.core = { inherit (config.account) homeDirectory; };
      programs = {
        ssh.account = config.account;
        git.account = config.account;
        jujutsu.account = config.account;
      };
    };
  };
  modulesFor =
    config:
    [
      (identityModule config)
      (hostFactsModule config)
    ]
    ++ layerModules "home"
    ++ profileModules "home" config;
  build =
    config:
    home-manager.lib.homeManagerConfiguration {
      pkgs = pkgsFor config.system;
      modules = modulesFor config;
    };
in
{
  inherit
    build
    modulesFor
    pkgsFor
    ;
}
