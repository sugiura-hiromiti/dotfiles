# Runs the script of `build-installer` against a fake `nix`, in a repository of
# its own (`run.sh`): which installer it chooses, and that it builds from the
# files under version control only, whatever fails.
{ lib, config }:
let
  inherit (config.layers.tools.installer.values) buildInstaller;
in
{
  layers.tools.installer.checks.build-installer-source-staging =
    pkgs:
    let
      # The identity of the build machine, whose Host has installers too.
      installedIdentity = pkgs.writeText "installer-build-machine-identity.json" (
        builtins.toJSON {
          host = "build-machine";
          deployment = "native";
        }
      );
      # The configurations of a fake Host, as the app lists the real ones. The
      # default session, the default theme and the default deployment of
      # `test-host` are neither the first nor the last ones, so that the app cannot
      # find them by their place.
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
