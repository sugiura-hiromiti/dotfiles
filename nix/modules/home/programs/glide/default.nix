{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  shared = import ../firefox-common.nix { inherit pkgs; };
  # This Program's configuration in the working copy of the repository, and the
  # same path relative to the home directory, which home.file takes.
  configDirectory = "${config.dotfiles.paths.repository}/nix/modules/home/programs/glide/config";
  homeConfigDirectory = lib.removePrefix "${config.home.homeDirectory}/" configDirectory;
in
mkProgram {
  inherit config;
  name = "glide";
  description = "Glide Browser";

  always = {
    dotfiles = {
      browserProviders = {
        glide = {
          command = lib.escapeShellArg (lib.getExe config.programs.glide-browser.finalPackage);
        };
      };
    };
  };

  implementation = {
    home = {
      file = {
        "${homeConfigDirectory}/tsconfig.json".text = builtins.toJSON {
          include = [ "glide.ts" ];
          compilerOptions = {
            target = "ESNext";
            module = "ESNext";
            moduleDetection = "force";
            lib = [
              "DOM"
              "DOM.Iterable"
              "DOM.AsyncIterable"
              "ESNext"
            ];
            types = [ "./glide.d.ts" ];
            strict = true;
            noEmit = true;
            skipLibCheck = true;
            erasableSyntaxOnly = true;
          };
        };
      };
    };
    programs = {
      glide-browser = {
        enable = true;

        inherit (shared) policies;

        # Glide keeps its profiles here: upstream passes it every path other than
        # its default. The profiles hold logins, and `path:.` copies even the
        # ignored files of the repository to the Nix store, which every user can
        # read. On NixOS, the desktopIntegration Feature keeps the directory
        # across boots.
        # TODO: move the profiles out of the repository on Darwin too.
        configPath =
          if pkgs.stdenv.hostPlatform.isLinux then ".local/share/glide" else "${homeConfigDirectory}/glide";

        profiles = {
          dflt = {
            isDefault = true;

            settings = shared.settings // {
              "dotfiles.glide.theme" = if config.dotfiles.theme.flavor == "latte" then "light" else "dark";
            };

            extensions = {
              force = true;
              packages = shared.extensions;
            };
          };
        };
      };
    };

    xdg = {
      configFile = {
        "glide" = {
          source = config.lib.file.mkOutOfStoreSymlink configDirectory;
        };
      };
    };
  };
}
