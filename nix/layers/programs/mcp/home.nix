# The MCP servers that the coding agents share, from the mcp-servers-nix input,
# and nix-agent on NixOS.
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
      # nix-agent runs in the NixOS system of the flake.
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
              # TODO: macのserenaがビルドエラーになる為一時的に無効化している
              enable = !pkgs.stdenv.hostPlatform.isDarwin;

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
