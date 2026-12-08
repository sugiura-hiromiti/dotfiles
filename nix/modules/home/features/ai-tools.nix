{
  config,
  lib,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.aiTools;
in
implementFeature {
  inherit config;
  name = "aiTools";
  imports = [
    ../../shared/features/ai-tools.nix
    ./ai-tools/mcp.nix
    ./ai-tools/codex.nix
    ./ai-tools/claude-code.nix
  ];
  options = {
    dotfiles = {
      features = {
        aiTools = {
          agentSkills = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Whether to install shared agent skills.";
            };

            source = lib.mkOption {
              type = lib.types.path;
              default = ../../../../agents/skills;
              description = "Repository-managed shared agent skills directory.";
            };

            target = lib.mkOption {
              type = lib.types.str;
              default = ".agents/skills";
              description = "Home-relative path where agent skills are exposed.";
            };
          };

        };
      };
    };
  };
  implementation = {
    dotfiles.programs.gh.requestedBy.aiTools = "the GitHub MCP server gets its token from gh";

    home.file = lib.mkIf cfg.agentSkills.enable {
      ${cfg.agentSkills.target}.source = cfg.agentSkills.source;
    };
  };
}
