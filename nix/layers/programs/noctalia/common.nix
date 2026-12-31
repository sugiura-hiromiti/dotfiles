{
  layers.programs.noctalia.common =
    { lib, ... }:
    {
      options.dotfiles.programs.noctalia.ddc.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "画面の明るさを、ddcutil を使って DDC で変えられるようにするかどうか。NixOS では、ddcutil が使う `/dev/i2c-*` も用意する。";
      };
    };
}
