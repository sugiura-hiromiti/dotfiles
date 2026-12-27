# coding agent が共有する MCP server。mcp-servers-nix の input から取る。
# NixOS では、nix-agent も加える。
{ mcp-servers-nix, ... }:
{
  layers.programs.mcp.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.mcp;
      # nix-agent は、flake の NixOS の system で動く。
      nixAgentMcpServers = lib.optionalAttrs (lib.elem "nixos" config.dotfiles.base.identity.targets) {
        nix-agent = {
          command = "nix-agent";
        };
      };
    in
    {
      imports = [ mcp-servers-nix.homeManagerModules.default ];

      config = lib.mkIf cfg.active {
        programs = {
          mcp = {
            enable = true;
            servers = nixAgentMcpServers;
          };
        };

        mcp-servers = {
          programs = {
            nixos = {
              enable = true;
            };
            context7 = {
              enable = true;
            };
            serena = {
              enable = true;
            };
            github = {
              enable = true;
              passwordCommand = {
                GITHUB_PERSONAL_ACCESS_TOKEN = [
                  (lib.getExe pkgs.gh)
                  "auth"
                  "token"
                  "--hostname"
                  "github.com"
                ];
              };
            };
          };
        };
      };
    };
}
