# Each kind of configuration: the flake output that holds it and the
# derivation that builds it, for the drv-paths app, until it moves to the
# layer of the tools and reads them of the mechanism (`nix/loader/assembly.nix`).
{
  home = {
    flakeOutput = "homeConfigurations";
    derivation = configuration: configuration.activationPackage;
  };
  nixos = {
    flakeOutput = "nixosConfigurations";
    derivation = configuration: configuration.config.system.build.toplevel;
  };
  darwin = {
    flakeOutput = "darwinConfigurations";
    derivation = configuration: configuration.system;
  };
}
