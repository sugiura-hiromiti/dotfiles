{
  layers.base.shells.darwin =
    { pkgs, ... }:
    {
      environment = {
        shells = [ pkgs.nushell ];
        systemPackages = [ pkgs.nushell ];
      };
    };
}
