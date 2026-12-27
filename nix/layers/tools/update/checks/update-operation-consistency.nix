# `update` の script を、専用のリポジトリの中で、偽の `nix` で動かす
# （`run.sh`）。何を選ぶかと、何が失敗しても、同時に何が動いても、source と、
# lock file と、有効にする構成が、互いに対応していることを確かめる。
{ lib, config }:
let
  inherit (config.layers.tools.update.values) script;
in
{
  layers.tools.update.checks.update-operation-consistency =
    pkgs:
    let
      fixtureSource = pkgs.runCommandLocal "update-source-fixture" { } ''
        mkdir -p "$out"
        printf '%s\n' L0 > "$out/flake.lock"
        printf '%s\n' S0 > "$out/source-marker"
      '';
      fixturePostPreflightBarrier = pkgs.writeShellScript "update-test-post-preflight-barrier" ''
        set -eu
        if [ "''${TEST_BLOCK_AFTER_PREFLIGHT:-0}" = 1 ]; then
          : > "''${TEST_STATE:?TEST_STATE is required}/after-preflight-waiting"
          while [ ! -e "$TEST_STATE/release-after-preflight" ]; do
            ${lib.getExe' pkgs.coreutils "sleep"} 0.05
          done
        fi
      '';
      fakeNix = pkgs.writeShellScriptBin "nix" (builtins.readFile ./fake-nix.sh);
      osRelease = pkgs.writeText "update-test-os-release" ''
        NAME=NixOS
        ID=nixos
        PRETTY_NAME="NixOS"
      '';
      # 1 日のどの時刻にも、同じ theme を使う。
      themeByHour = lib.genAttrs (map (lib.fixedWidthNumber 2) (lib.range 0 23)) (_: "dark");

      fixtureOperationApp = pkgs.writeTextFile {
        name = "dotfiles-operation-test";
        executable = true;
        text = ''
          #!${lib.getExe pkgs.nushell} --no-config-file
          const SOURCE = "${fixtureSource}"
          const GIT = "${lib.getExe pkgs.git}"
          const MKDIR = "${lib.getExe' pkgs.coreutils "mkdir"}"
          ${builtins.readFile ../operation.nu}
          let targets = [
            {
              name: "home-test"
              eval: "homeConfigurations.home-test.activationPackage.drvPath"
              authorize: []
              switch: ["nix" "run" "nixpkgs#home-manager" "--" "switch" "--flake"]
            }
            {
              name: "home-test-second"
              eval: "homeConfigurations.home-test-second.activationPackage.drvPath"
              authorize: []
              switch: ["nix" "run" "nixpkgs#home-manager" "--" "switch" "--flake"]
            }
          ]
          run-operation (pwd | path expand --strict) $SOURCE $targets
        '';
      };
      fixturePlan = pkgs.writeText "update-plan-fixture.json" (
        builtins.toJSON {
          aliases.test = "test";
          defaultHosts.tester = "test";
          inherit themeByHour;
          hosts.test = {
            deployments = [ ];
            defaultDeployment = null;
            autoSession = {
              gui = "tty";
              tty = "tty";
            };
            defaultSession = "tty";
            home.tester.dark.tty = {
              name = "home-test";
              eval = "homeConfigurations.home-test.activationPackage.drvPath";
              authorize = [ (toString fixturePostPreflightBarrier) ];
              switch = [
                "nix"
                "run"
                "nixpkgs#home-manager"
                "--"
                "switch"
                "--flake"
              ];
            };
            system = null;
          };
        }
      );
      fixtureApp = script pkgs {
        source = fixtureSource;
        planFile = fixturePlan;
        identityPath = "identity.json";
      };

      fixtureSystemTarget = deployment: session: ready: {
        name = "nixos-${deployment}-${session}-test";
        eval = "nixosConfigurations.nixos-${deployment}-${session}-test.config.system.build.toplevel.drvPath";
        inherit ready;
        authorize = [ ];
        # 偽の activation をここでも使い、テストを動かす機器を切り替えずに、
        # 何を選ぶかを確かめる。
        switch = [
          "nix"
          "run"
          "nixpkgs#home-manager"
          "--"
          "switch"
          "--flake"
        ];
      };
      fixtureSystemHost = {
        deployments = [
          "parallels"
          "qemu"
          "pending"
        ];
        defaultDeployment = "parallels";
        autoSession = {
          gui = "tty";
          tty = "tty";
        };
        defaultSession = "gui";
        # Home の target も置く。Home がないことの陰に、`ready` の扱いの誤りが
        # 隠れないようにするため。
        home.tester.dark.tty = fixtureSystemTarget "home" "tty" true;
        system = {
          kind = "nixos";
          targets = lib.genAttrs [ "parallels" "qemu" "pending" ] (deployment: {
            dark = lib.genAttrs [ "gui" "tty" ] (
              session: fixtureSystemTarget deployment session (deployment != "pending")
            );
          });
        };
      };
      fixtureNixosPlan = pkgs.writeText "update-nixos-plan-fixture.json" (
        builtins.toJSON {
          aliases = {
            test = "test";
            logical-test = "test";
            other = "other";
            nodefault = "nodefault";
          };
          defaultHosts.tester = "test";
          inherit themeByHour;
          hosts = {
            test = fixtureSystemHost;
            other = fixtureSystemHost;
            nodefault = fixtureSystemHost // {
              defaultDeployment = null;
            };
          };
        }
      );
      fixtureNativeNixosApp = script pkgs {
        source = fixtureSource;
        planFile = fixtureNixosPlan;
        identityPath = "identity.json";
      };
      fixtureNixosApp = pkgs.runCommandLocal "update-nixos-fixture-runtime" { } ''
        # Linux exercises the native detector through libredirect. Darwin simulates
        # the same NixOS environment without changing the production script.
        ${
          if pkgs.stdenv.hostPlatform.isLinux then
            "cp ${fixtureNativeNixosApp} \"$out\""
          else
            ''
              substitute ${fixtureNativeNixosApp} "$out" \
                --replace-fail '$nu.os-info.name == "macos"' 'false' \
                --replace-fail '$nu.os-info.name == "linux"' 'true' \
                --replace-fail '/etc/os-release' '${osRelease}'
            ''
        }
        chmod +x "$out"
      '';
    in
    pkgs.runCommandLocal "update-operation-consistency-check"
      {
        nativeBuildInputs = [
          fakeNix
          pkgs.bash
          pkgs.coreutils
          pkgs.git
          pkgs.nushell
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.libredirect.hook ];
        UPDATE_APP = toString fixtureApp;
        UPDATE_NIXOS_APP = toString fixtureNixosApp;
        OPERATION_APP = toString fixtureOperationApp;
        NIX_REDIRECTS = "/etc/os-release=${osRelease}";
      }
      ''
        export PATH="${fakeNix}/bin:$PATH"
        bash ${./run.sh}
        touch "$out"
      '';
}
