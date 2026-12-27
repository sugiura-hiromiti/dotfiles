{
  layers.programs.mcp.home =
    { lib, pkgs, ... }:
    {
      mcp-servers.programs.serena.enable = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (lib.mkForce false);
    };
}
