# Krita, the painting application, from nixpkgs.
{
  layers.programs.krita.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.krita.active {
        home.packages = [ pkgs.krita ];
      };
    };
}
