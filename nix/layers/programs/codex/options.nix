{ lib, ... }:
{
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
}
