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
  # until the Hosts move (docs/flake-modules.md 5): the person who uses the
  # account of the Home.
  hostFactsModule =
    config:
    let
      inherit (config.account) person;
    in
    {
      dotfiles = {
        base.users.accounts.${config.accountName}.person = { inherit (person) name email; };
        programs.ssh = { inherit (person.ssh) includes settings; };
      };
    };
  modulesFor =
    config:
    [
      (identityModule config)
      (hostFactsModule config)
    ]
    ++ layerModules { class = "home"; }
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
