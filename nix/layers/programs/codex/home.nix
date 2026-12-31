{ config, ... }:
let
  inherit (config.layers.programs.mcp.values) serenaWith;
in
{
  layers.programs.codex.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.codex;

      # 頼まれなくても Codex が使ってよいと、`agents/openai.yaml` に書いた、
      # skill の写し。
      implicitSkill =
        name: directory:
        let
          openaiYaml = builtins.readFile "${directory}/agents/openai.yaml";
          needsImplicitPatch = lib.hasInfix "allow_implicit_invocation: false" openaiYaml;
          allowsImplicit = lib.hasInfix "allow_implicit_invocation: true" openaiYaml;
        in
        assert needsImplicitPatch || allowsImplicit;
        pkgs.runCommand "${name}-implicit-skill" { } ''
          cp -R ${directory} "$out"
          chmod -R u+w "$out"
          ${lib.optionalString needsImplicitPatch ''
            substituteInPlace "$out/agents/openai.yaml" \
              --replace-fail \
              "allow_implicit_invocation: false" \
              "allow_implicit_invocation: true"
          ''}
        '';

      # option `skills` の 1 つの項目から、Codex に入れるものを作る。
      installedSkill =
        name: skill:
        if skill ? implicit then
          implicitSkill name skill.implicit
        else if skill ? withInstructions then
          pkgs.writeTextDir "SKILL.md" (
            builtins.readFile "${skill.withInstructions.directory}/SKILL.md"
            + "\n"
            + skill.withInstructions.instructions
          )
        else
          skill.directory;
    in
    {
      options.dotfiles.programs.codex = {
        skills = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.attrTag {
              directory = lib.mkOption {
                type = lib.types.path;
                description = "そのまま入れる skill の directory。";
              };
              implicit = lib.mkOption {
                type = lib.types.path;
                description = "頼まれなくても Codex が使ってよい skill の directory。`agents/openai.yaml` でそれを許した写しを入れる。";
              };
              withInstructions = lib.mkOption {
                type = lib.types.submodule {
                  options = {
                    directory = lib.mkOption {
                      type = lib.types.path;
                      description = "skill の directory。";
                    };
                    instructions = lib.mkOption {
                      type = lib.types.lines;
                      description = "`SKILL.md` の後ろに足す指示。";
                    };
                  };
                };
                description = "指示を足す skill。入れるのは `SKILL.md` だけ。";
              };
            }
          );
          default = { };
          description = "Codex に入れる skill。名前で引く。入れ方は、3 つから選ぶ。";
        };

        skillsDirectory = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "skill を並べた directory。`~/.agents/skills` から link する。";
        };
      };

      config = {
        home.file.".agents/skills" = lib.mkIf (cfg.skillsDirectory != null) {
          source = cfg.skillsDirectory;
        };

        programs.codex = {
          enable = true;
          enableMcpIntegration = true;
          skills = lib.mapAttrs installedSkill cfg.skills;
          context = ''
            if command execution failed and repository contains flake.nix at root, retry with nix's devshell or execute via `direnv exec`.
            if the repository is managed with Jujutsu(jj), prefer using jj over git for version-control operations.
            use serena if possible. if anything is unclear, please make sure to ask for clarification.
          '';
          settings = {
            model = "gpt-6.2-astra";
            model_reasoning_effort = "ultra";
            hide_agent_reasoning = true;
            network_access = true;
            approval_policy = "never";
            sandbox_mode = "workspace-write";
            features.web_search_requests = true;
            sandbox_workspace_write.network_access = true;
            tui = {
              notifications = true;
              status_line = [
                "model-with-reasoning"
                "context-remaining"
                "five-hour-limit"
                "current-dir"
              ];
            };
            projects = {
              "${config.dotfiles.base.paths.repository}".trust_level = "trusted";
              "${config.dotfiles.base.paths.workspaceRoot}/poison_girl".trust_level = "trusted";
            };
            mcp_servers = serenaWith config.programs.mcp.servers [
              "--context"
              "codex"
              "--project-from-cwd"
            ];
          };
        };
      };
    };
}
