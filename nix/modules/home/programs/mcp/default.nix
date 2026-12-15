{
  config,
  lib,
  pkgs,
  systemTargetKind,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  nixAgentMcpServers = lib.optionalAttrs (systemTargetKind == "nixos") {
    nix-agent = {
      command = "nix-agent";
    };
  };
in
mkProgram {
  inherit config;
  name = "mcp";
  description = "the MCP servers that the coding agents share";
  implementation = {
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
}
