# Codex, with its settings, its context and the Serena server of the agents,
# and the skills of its entry, each installed in one of three ways.
{ config, ... }:
let
  inherit (config.library.settings) defaults;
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

      serenaMcp = config.programs.mcp.servers.serena;
      codexSerenaMcp = {
        inherit (serenaMcp) command;
        args = serenaMcp.args ++ [
          "--context"
          cfg.mcp.serena.context
          "--project-from-cwd"
        ];
      };

      # A copy of the skill whose `agents/openai.yaml` lets Codex use it without
      # being asked.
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

      # What Codex installs for a skill of the entry, by the way that it names.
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

      defaultCodexSettings = {
        model = "gpt-6.2-astra";
        model_reasoning_effort = "ultra";
        hide_agent_reasoning = true;
        network_access = true;
        approval_policy = "never";
        sandbox_mode = "workspace-write";
        features = {
          web_search_requests = true;
        };
        sandbox_workspace_write = {
          network_access = true;
        };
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
          "${config.dotfiles.base.paths.repository}" = {
            trust_level = "trusted";
          };
          "${config.dotfiles.base.paths.workspaceRoot}/poison_girl" = {
            trust_level = "trusted";
          };
        };
        mcp_servers = lib.optionalAttrs (config.programs.mcp.servers ? serena) {
          serena = codexSerenaMcp;
        };
      };
    in
    {
      options.dotfiles.programs.codex = {
        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.codex;
          description = "Codex package.";
        };

        context = lib.mkOption {
          type = lib.types.lines;
          default = ''
            if command execution failed and repository contains flake.nix at root, retry with nix's devshell or execute via `direnv exec`.
            if the repository is managed with Jujutsu(jj), prefer using jj over git for version-control operations.
            use serena if possible. if anything is unclear, please make sure to ask for clarification.
          '';
          description = "AGENTS.md-style context injected into Codex.";
        };

        settings = lib.mkOption {
          # The attribute set form of the upstream option.
          inherit (pkgs.formats.toml { }) type;
          default = { };
          description = "Codex settings, merged with the ones that this Program defines.";
        };

        skills = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.attrTag {
              directory = lib.mkOption {
                type = lib.types.path;
                description = "The directory of a skill that Codex installs as it is.";
              };
              implicit = lib.mkOption {
                type = lib.types.path;
                description = ''
                  The directory of a skill that Codex may use without being asked:
                  Codex installs a copy whose `agents/openai.yaml` allows it.
                '';
              };
              withInstructions = lib.mkOption {
                type = lib.types.submodule {
                  options = {
                    directory = lib.mkOption {
                      type = lib.types.path;
                      description = "The directory of the skill.";
                    };
                    instructions = lib.mkOption {
                      type = lib.types.lines;
                      description = "The instructions, which follow the `SKILL.md` of the skill.";
                    };
                  };
                };
                description = ''
                  A skill with instructions of this installation: Codex installs
                  the `SKILL.md` of the skill alone, followed by them.
                '';
              };
            }
          );
          default = { };
          description = "The skills that Codex installs, by name, each in one of three ways.";
        };

        skillsDirectory = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "A directory of skills, to which `~/.agents/skills` links.";
        };

        acp = {
          enable = lib.mkOption {
            type = lib.types.bool;
            # NOTE: codex-acp is currently archived
            default = false;
            description = "Whether to install the Codex ACP package.";
          };
          package = lib.mkOption {
            type = lib.types.package;
            default = pkgs.codex-acp;
            defaultText = lib.literalExpression "pkgs.codex-acp";
            description = "Codex ACP package.";
          };
        };

        mcp = {
          serena = {
            context = lib.mkOption {
              type = lib.types.str;
              default = "codex";
              description = "Serena context passed to the Codex MCP server.";
            };
          };
        };
      };

      config = lib.mkIf config.dotfiles.programs.codex.active {
        dotfiles.programs.codex.settings = defaults defaultCodexSettings;

        home = {
          file.".agents/skills" = lib.mkIf (cfg.skillsDirectory != null) {
            source = cfg.skillsDirectory;
          };
          packages = lib.optional cfg.acp.enable cfg.acp.package;
        };

        programs = {
          codex = {
            enable = true;
            enableMcpIntegration = true;
            inherit (cfg) package settings;
            skills = lib.mapAttrs installedSkill cfg.skills;
            inherit (cfg) context;
          };
        };
      };
    };
}
