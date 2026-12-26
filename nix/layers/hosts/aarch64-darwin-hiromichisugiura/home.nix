{ config, ... }:
let
  person = config.library.people.sugiura-hiromiti;
in
{
  layers.hosts.aarch64-darwin-hiromichisugiura.home.dotfiles = {
    base.users.accounts.hiromichisugiura.person = { inherit (person) name email; };
    programs = {
      # nixpkgs' wrapper makes Claude Code trust only the system store, and this
      # Mac's store alone does not verify Anthropic's hosts.
      claude-code.settings.env.CLAUDE_CODE_CERT_STORE = "bundled,system";
      ssh = { inherit (person.ssh) includes settings; };
    };
  };
}
