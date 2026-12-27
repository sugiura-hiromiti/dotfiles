{ config, ... }:
let
  person = config.library.people.sugiura-hiromiti;
in
{
  layers.hosts.aarch64-darwin-hiromichisugiura.home.dotfiles = {
    base.users.accounts.hiromichisugiura.person = { inherit (person) name email; };
    programs = {
      # nixpkgs の wrapper は、Claude Code に、system の証明書の store だけを
      # 信頼させる。この Mac の store だけでは、Anthropic の host を
      # 検証できない。
      claude-code.settings.env.CLAUDE_CODE_CERT_STORE = "bundled,system";
      ssh = { inherit (person.ssh) includes settings; };
    };
  };
}
