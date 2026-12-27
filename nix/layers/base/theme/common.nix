# どの target にも共通の、構成の theme。flavor は、
# 構成の theme（`dotfiles.base.identity.runtime.theme`）で決まる。
# theme を Catppuccin の flavor に対応させるのは、この file だけ。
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
        description = "Catppuccin flavor of this configuration, derived from `dotfiles.base.identity.runtime.theme`. Programs that need colors read it.";
      };

      # 既定値ではなく定義にして、2 つ目の定義があれば評価が止まるようにする。
      config.dotfiles.base.theme.flavor = flavors.${config.dotfiles.base.identity.runtime.theme};
    };
}
