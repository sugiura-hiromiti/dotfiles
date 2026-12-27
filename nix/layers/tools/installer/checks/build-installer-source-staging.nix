# `build-installer` の script を、専用のリポジトリの中で、偽の `nix` で動かす
# （`run.sh`）。どの installer を選ぶかと、何が失敗しても、
# version 管理されている file だけから build することを確かめる。
{ lib, config }:
let
  inherit (config.layers.tools.installer.values) buildInstaller;
in
{
  layers.tools.installer.checks.build-installer-source-staging =
    pkgs:
    let
      # build する機器の identity。その機器の Host にも、installer がある。
      installedIdentity = pkgs.writeText "installer-build-machine-identity.json" (
        builtins.toJSON {
          host = "build-machine";
          deployment = "native";
        }
      );
      # 偽の Host の構成を、app が本物を並べるのと同じ形で並べる。
      # `test-host` の既定の session・theme・deployment は、
      # 最初でも最後でもない。だから、app は、並んだ位置では見つけられない。
      declared =
        host: system: deployments: defaultDeployment:
        map
          (
            {
              deployment,
              session,
              theme,
            }:
            {
              name = "${host}--deployment-${deployment}--session-${session}--theme-${theme}";
              inherit system host deployment;
              default = {
                deployment = deployment == defaultDeployment;
                session = session == "default";
                theme = theme == "default";
              };
            }
          )
          (
            lib.cartesianProduct {
              deployment = deployments;
              session = [
                "first"
                "default"
                "last"
              ];
              theme = [
                "first"
                "default"
                "last"
              ];
            }
          );
      installers =
        declared "arm-host" "aarch64-linux" [ "native" ] "native"
        ++ declared "build-machine" "x86_64-linux" [ "native" ] "native"
        ++ declared "no-default" "x86_64-linux" [ "a" "b" ] null
        ++ declared "test-host" "x86_64-linux" [ "native" "parallels" "qemu" ] "parallels";
      fakeNix = pkgs.writeShellScript "build-installer-fake-nix" (builtins.readFile ./fake-nix.sh);
      fakeMktemp = pkgs.writeShellScript "build-installer-fake-mktemp" (
        builtins.readFile ./fake-mktemp.sh
      );
      app = buildInstaller pkgs {
        inherit installers;
        nixExecutable = fakeNix;
      };
      unsafeTempApp = buildInstaller pkgs {
        inherit installers;
        nixExecutable = fakeNix;
        mktempExecutable = fakeMktemp;
      };
    in
    pkgs.runCommandLocal "build-installer-source-staging-check"
      {
        nativeBuildInputs = [
          pkgs.bash
          pkgs.coreutils
          pkgs.git
          pkgs.jujutsu
          pkgs.nix
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.libredirect.hook ];
        BUILD_INSTALLER_APP = toString app;
        BUILD_INSTALLER_UNSAFE_TEMP_APP = toString unsafeTempApp;
        NIX_CONFIG = "experimental-features = nix-command flakes";
        INSTALLER_IDENTITY_REDIRECT = pkgs.stdenv.hostPlatform.isLinux;
        INSTALLED_IDENTITY = installedIdentity;
        NIX_REDIRECTS = "/etc/dotfiles/identity.json=${installedIdentity}";
      }
      ''
        bash ${./run.sh}
        touch "$out"
      '';
}
