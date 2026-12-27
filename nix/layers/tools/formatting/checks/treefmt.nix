# リポジトリのどの file も、format 済みであること。
{ config, source }:
let
  # `.git` を除いた source。treefmt-nix の check は、新しい Git のリポジトリに
  # source を commit し、treefmt を動かし、変わった所を `git diff` で
  # 見つける。`path:` の flake は `.git` も写すので、check は、
  # そのリポジトリをそのまま使う。すると、working copy に変更がないときに、
  # commit するものがなく、check が失敗する。
  projectRoot = builtins.path {
    name = "source";
    path = source;
    filter = path: _type: baseNameOf path != ".git";
  };
in
{
  layers.tools.formatting.checks.treefmt =
    pkgs: (config.layers.tools.formatting.values.treefmt pkgs).check projectRoot;
}
