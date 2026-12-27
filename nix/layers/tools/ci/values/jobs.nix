# CI が、platform `system` のために動かす job。`outputs`（flake の
# 出力）のうち、`nix flake check` がその platform で調べる attribute ごとに
# 1 つと、`nix flake check` が知らない installer ごとに 1 つある。
# CI は、`non-vm` が集める、VM の要らない check を build する。
# VM を動かすほかの check と、ほかの出力は、評価だけする。`non-vm` が集める
# check にはそれぞれ job があるので、`non-vm` 自身の job は作らない。
# NixOS の構成は、platform ごとの出力ではないので、Linux の platform の
# job が、すべてを評価する。
{ lib }:
{
  layers.tools.ci.values.jobs =
    { outputs, system }:
    let
      # platform の `output` にある `name` の attribute path。
      # その後に `rest` を付ける。
      attr =
        output: rest: name:
        "${output}.${system}.${lib.strings.escapeNixIdentifier name}${rest}";
      namesOf = output: lib.attrNames (outputs.${output}.${system} or { });
      checks = outputs.checks.${system};
      # `non-vm` がなければ、CI は、どの check も build しなくなる。
      nonVm =
        checks.non-vm
          or (throw "The CI builds the checks that `checks.${system}.non-vm` collects, but there is no such check.");
      built = lib.attrNames nonVm.entries;
      vmChecks = lib.attrNames (lib.removeAttrs checks ([ "non-vm" ] ++ built));
      nixosConfigurations = lib.optionals (lib.systems.elaborate system).isLinux (
        lib.attrNames (outputs.nixosConfigurations or { })
      );
    in
    {
      build = map (attr "checks" "") built;
      evaluate =
        map (attr "checks" ".drvPath") vmChecks
        ++ map (attr "devShells" ".drvPath") (namesOf "devShells")
        ++ map (attr "apps" ".program") (namesOf "apps")
        ++ map (attr "installers" ".drvPath") (namesOf "installers")
        ++ lib.optional (outputs ? formatter.${system}) "formatter.${system}.drvPath"
        ++ map (
          name:
          "nixosConfigurations.${lib.strings.escapeNixIdentifier name}.config.system.build.toplevel.drvPath"
        ) nixosConfigurations;
    };
}
