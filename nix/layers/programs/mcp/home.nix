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
      nixAgentMcpServers = lib.optionalAttrs (cfg.systemTargetKind == "nixos") {
        nix-agent = {
          command = "nix-agent";
        };
      };
    in
    {
      imports = [ mcp-servers-nix.homeManagerModules.default ];

      options.dotfiles.programs.mcp.systemTargetKind = lib.mkOption {
        type = lib.types.nullOr (
          lib.types.enum [
            "nixos"
            "darwin"
          ]
        );
        description = ''
          The system configuration of the Host that holds the Home: "nixos",
          "darwin", or null for a Home on its own. nix-agent is a server on
          NixOS. Until the Hosts move, the Home assembly writes it.
        '';
      };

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
