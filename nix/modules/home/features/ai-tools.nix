{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.aiTools;
in
implementFeature {
  inherit config;
  name = "aiTools";
  imports = [ ../../shared/features/ai-tools.nix ];

  options.dotfiles.features.aiTools = {
    claudeCode.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to request Claude Code.";
    };
    codex.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to request Codex.";
    };
  };

  implementation.dotfiles.programs = {
    claude-code.requestedBy = lib.mkIf cfg.claudeCode.enable {
      aiTools = "dotfiles.features.aiTools.claudeCode.enable selects it";
    };
    codex.requestedBy = lib.mkIf cfg.codex.enable {
      aiTools = "dotfiles.features.aiTools.codex.enable selects it";
    };
    gh.requestedBy.aiTools = "the GitHub MCP server gets its token from gh";
    mcp.requestedBy.aiTools = "the agents share its servers";
  };
}
