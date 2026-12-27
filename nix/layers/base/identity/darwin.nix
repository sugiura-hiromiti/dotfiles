# 動いている system の Host と deployment を、file に書く。
# `update` の app は、何を rebuild するかを、ここから読む。
{
  layers.base.identity.darwin =
    { config, ... }:
    {
      environment.etc."dotfiles/identity.json".text = builtins.toJSON {
        inherit (config.dotfiles.base.identity) host deployment;
      };
    };
}
