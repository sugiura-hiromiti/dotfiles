# `build-installer` の script を、専用のリポジトリの中で、偽の `nix` で動かす
# （`run.sh`）。どの installer を選ぶかを確かめる。
{ lib, config }:
{
  layers.tools.installer.checks.build-installer =
    pkgs:
    let
      # build する機器の identity。その機器の Host にも、installer がある。
      installedIdentity = pkgs.writeText "installer-build-machine-identity.json" (
        builtins.toJSON {
          host = "build-machine";
          deployment = "native";
        }
      );
      # 偽の Host の構成。`test-host` の既定の session・theme・deployment は、
      # 並んだ位置では見つけられないように、最初にも最後にも置かない。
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
      app = config.layers.tools.installer.values.buildInstaller pkgs {
        installers =
          declared "arm-host" "aarch64-linux" [ "native" ] "native"
          ++ declared "build-machine" "x86_64-linux" [ "native" ] "native"
          ++ declared "no-default" "x86_64-linux" [ "a" "b" ] null
          ++ declared "test-host" "x86_64-linux" [ "native" "parallels" "qemu" ] "parallels";
        nixExecutable = pkgs.writeShellScript "build-installer-fake-nix" (builtins.readFile ./fake-nix.sh);
      };
    in
    pkgs.runCommandLocal "build-installer-check"
      {
        nativeBuildInputs = [
          pkgs.git
          pkgs.jujutsu
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.libredirect.hook ];
        BUILD_INSTALLER_APP = app;
        INSTALLER_IDENTITY_REDIRECT = pkgs.stdenv.hostPlatform.isLinux;
        INSTALLED_IDENTITY = installedIdentity;
        NIX_REDIRECTS = "/etc/dotfiles/identity.json=${installedIdentity}";
      }
      ''
        bash ${./run.sh}
        touch "$out"
      '';
}
