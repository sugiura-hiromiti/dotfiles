# Each kind of configuration: the flake output that holds it and the
# derivation that builds it. The build checks and the drv-paths app both read
# this, so they name the same derivation.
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
