# coding agent が共有する MCP server。
{
  lib,
  pkgs,
  mcp-servers-nix,
  ...
}:
{
  imports = [ mcp-servers-nix.homeManagerModules.default ];

  programs.mcp.enable = true;

  mcp-servers.programs = {
    nixos.enable = true;
    context7.enable = true;
    serena.enable = true;
    github = {
      enable = true;
      passwordCommand.GITHUB_PERSONAL_ACCESS_TOKEN = [
        (lib.getExe pkgs.gh)
        "auth"
        "token"
        "--hostname"
        "github.com"
      ];
    };
  };
}
