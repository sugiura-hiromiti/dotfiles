{
  lib,
  pkgs,
  config,
  systemTargetKind,
  ...
}:
let
  cfg = config.dotfiles.features.aiTools;
  nixAgentMcpServers = lib.optionalAttrs (systemTargetKind == "nixos") {
    nix-agent = {
      command = "nix-agent";
    };
  };
in
{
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
          # TODO: macのserenaがビルドエラーになる為一時的に無効化している。またこう言う例外的処理はexception modulesが担うべきだが、まだそれを導入するリファクタがされていないのでここに直接書く
          enable = if pkgs.stdenv.hostPlatform.isDarwin then false else true;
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
