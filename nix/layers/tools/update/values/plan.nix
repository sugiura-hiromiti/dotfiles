# `update` の plan。script が、platform `system` で、何から選ぶかを
# 書いたもの。仕組みが持つ形（`nix/loader/assembly.nix`）の
# `configurations` と、それぞれの Host の network での名前
# （`networkNames`）から作る。
{ lib }:
{
  layers.tools.update.values.plan =
    {
      system,
      configurations,
      networkNames,
    }:
    let
      # script が、class ごとに、どう構成に切り替えるか。先に権限を求める
      # command と、構成を最後の引数に取る command を持つ。
      policies = {
        home = {
          authorize = [ ];
          switch = [
            "nix"
            "run"
            "nixpkgs#home-manager"
            "--"
            "switch"
            "--flake"
          ];
        };
        nixos = {
          authorize = [
            "sudo"
            "-v"
          ];
          switch = [
            "sudo"
            "nixos-rebuild"
            "switch"
            "--flake"
          ];
        };
        darwin = {
          authorize = [
            "sudo"
            "-v"
          ];
          switch = [
            "sudo"
            "-H"
            "nix"
            "--extra-experimental-features"
            "nix-command flakes"
            "run"
            "nix-darwin"
            "--"
            "switch"
            "--flake"
          ];
        };
      };

      onSystem = lib.mapAttrs (_: lib.filterAttrs (_: one: one.system == system)) configurations;
      hosts = lib.unique (
        lib.concatMap (ones: map (one: one.identity.host) (lib.attrValues ones)) (lib.attrValues onSystem)
      );

      # `ones`（1 つの Host の、`class` の構成）の target。`part`（account か
      # deployment）、theme、session の順に引く。
      targets =
        class: part: ones:
        lib.foldl' lib.recursiveUpdate { } (
          lib.mapAttrsToList (
            name:
            {
              identity,
              attrPath,
              ready,
              ...
            }:
            lib.setAttrByPath
              [
                identity.${part}
                identity.runtime.theme
                identity.runtime.session
              ]
              (
                policies.${class}
                // {
                  inherit name ready;
                  eval = lib.concatMapStringsSep "." lib.strings.escapeNixIdentifier (attrPath ++ [ "drvPath" ]);
                }
              )
          ) ones
        );

      # script が `host` について必要とするものと、その primary account。
      hostPlan =
        host:
        let
          own = lib.mapAttrs (_: lib.filterAttrs (_: one: one.identity.host == host)) onSystem;
          # system があるなら、その class。
          kind = lib.findFirst (class: own.${class} != { }) null [
            "nixos"
            "darwin"
          ];
          homes = lib.attrValues own.home;
          systems = lib.optionals (kind != null) (lib.attrValues own.${kind});
          # `ones` のうち、`mark` の値が Host の既定である、最初のもの。
          marked = mark: ones: lib.findFirst (one: one.default.${mark}) null ones;
          sessions = map (one: one.identity.runtime.session) (homes ++ systems);
          defaultSession = (marked "session" (homes ++ systems)).identity.runtime.session;
          defaultSystem = marked "deployment" systems;
        in
        {
          # system の account は、その Host の primary account。
          primaryAccount =
            (if systems == [ ] then marked "account" homes else lib.head systems).identity.account;
          plan = {
            inherit defaultSession;
            # 機器の今の session に当てる session。Host にその構成があれば
            # 同じもの、なければ Host の既定。
            autoSession = lib.genAttrs [ "gui" "tty" ] (
              session: if lib.elem session sessions then session else defaultSession
            );
            deployments = lib.unique (map (one: one.identity.deployment) systems);
            defaultDeployment = if defaultSystem == null then null else defaultSystem.identity.deployment;
            home = targets "home" "account" own.home;
            system =
              if kind == null then
                null
              else
                {
                  inherit kind;
                  targets = targets kind "deployment" own.${kind};
                };
          };
        };
      plans = lib.genAttrs hosts hostPlan;

      # 人が Host を呼ぶときの名前。Host 自身の名前と、network での名前。
      aliases = lib.concatMap (
        host:
        map (alias: lib.nameValuePair alias host) (
          lib.unique [
            host
            networkNames.${host}
          ]
        )
      ) hosts;
    in
    {
      aliases =
        lib.throwIfNot (lib.allUnique (map (alias: alias.name) aliases))
          "Two Hosts on `${system}` have one name, so `update` cannot tell them apart: ${
            lib.concatMapStringsSep ", " (alias: "${alias.name} (${alias.value})") aliases
          }."
          (lib.listToAttrs aliases);
      # TODO: account から Host を決めるのは、update が選ぶときの
      # 手がかりとして扱い、まだ、いつも成り立つ約束とはしない。
      # Host と account の意味が Host の model で正式に決まったら、
      # あいまいなときの扱いを見直す。
      defaultHosts = lib.listToAttrs (
        lib.mapAttrsToList (host: { primaryAccount, ... }: lib.nameValuePair primaryAccount host) plans
      );
      hosts = lib.mapAttrs (_: { plan, ... }: plan) plans;
      themeByHour = lib.listToAttrs (
        map (
          hour:
          lib.nameValuePair (lib.fixedWidthNumber 2 hour) (if hour >= 6 && hour < 18 then "light" else "dark")
        ) (lib.range 0 23)
      );
    };
}
