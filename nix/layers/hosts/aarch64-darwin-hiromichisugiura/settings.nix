{ library, ... }:
let
  person = library.people.sugiura-hiromiti;
in
{
  programs = {
    # nixpkgs の wrapper は、Claude Code に、system の証明書の store だけを
    # 信頼させる。この Mac の store だけでは、Anthropic の host を検証できない。
    claude-code.settings.env.CLAUDE_CODE_CERT_STORE = "bundled,system";
    git.person = { inherit (person) name email; };
    ssh = { inherit (person.ssh) includes settings; };
  };
}
