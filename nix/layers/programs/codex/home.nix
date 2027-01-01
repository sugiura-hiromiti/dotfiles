{
  config,
  lib,
  pkgs,
  layers,
  library,
  ...
}:
let
  inherit (layers.programs.mcp.values) serenaWith;
  cfg = config.dotfiles.programs.codex;
  directories = library.directories.under config.home.homeDirectory;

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
        "${directories.repository}".trust_level = "trusted";
        "${directories.workspace}/poison_girl".trust_level = "trusted";
      };
      mcp_servers = serenaWith config.programs.mcp.servers [
        "--context"
        "codex"
        "--project-from-cwd"
      ];
    };
  };
}
