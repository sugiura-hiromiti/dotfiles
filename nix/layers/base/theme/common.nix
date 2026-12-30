# 構成の theme を Catppuccin の flavor に対応させるのは、この file だけ。
{
  layers.base.theme.common =
    { config, lib, ... }:
    let
      flavors = {
        light = "latte";
        dark = "frappe";
      };
    in
    {
      options.dotfiles.base.theme.flavor = lib.mkOption {
        type = lib.types.enum (lib.attrValues flavors);
        readOnly = true;
        description = "`dotfiles.base.identity.runtime.theme` で決まる、Catppuccin の flavor。色の要る Program が読む。";
      };

      config.dotfiles.base.theme.flavor = flavors.${config.dotfiles.base.identity.runtime.theme};
    };
}
