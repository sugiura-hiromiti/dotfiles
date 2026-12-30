# app の `update` は、動いている system のどの構成を rebuild するかを、
# この file で決める。
{
  layers.base.identity.darwin =
    { config, ... }:
    {
      environment.etc."dotfiles/identity.json".text = builtins.toJSON {
        inherit (config.dotfiles.base.identity) host deployment;
      };
    };
}
