{
  layers.base.fonts.home =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.plemoljp-nf ];
    };
}
