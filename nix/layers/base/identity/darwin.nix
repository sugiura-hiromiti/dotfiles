# The Host and the deployment of the running system, in a file: the `update`
# app reads there what it rebuilds.
{
  layers.base.identity.darwin =
    { config, ... }:
    {
      environment.etc."dotfiles/identity.json".text = builtins.toJSON {
        inherit (config.dotfiles.base.identity) host deployment;
      };
    };
}
