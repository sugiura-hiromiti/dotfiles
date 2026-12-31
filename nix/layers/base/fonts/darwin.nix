{
  layers.base.fonts.darwin =
    { pkgs, ... }:
    {
      fonts.packages = [ pkgs.maple-mono.NF-CN ];
    };
}
