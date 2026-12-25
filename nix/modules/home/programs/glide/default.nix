{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  shared = (import ../../../../layers/programs/firefox/values.nix).layers.programs.firefox.values.shared pkgs;
  # This Program's configuration in the working copy of the repository, and the
  # same path relative to the home directory, which home.file takes.
  configDirectory = "${config.dotfiles.base.paths.repository}/nix/modules/home/programs/glide/config";
  homeConfigDirectory = lib.removePrefix "${config.home.homeDirectory}/" configDirectory;
in
mkProgram {
  inherit config;
  name = "glide";
  description = "Glide Browser";

  always = {
    dotfiles.base.providers = {
      browser = {
        glide = {
          command = lib.escapeShellArg (lib.getExe config.programs.glide-browser.finalPackage);
        };
      };
      handler.glide = {
        linux = {
          desktopId = "glide.desktop";
          mimeTypes.browser = shared.mimeTypes;
        };
        darwin = {
          app = "${config.programs.glide-browser.finalPackage}/Applications/Glide.app";
          schemes.browser = shared.urlSchemes;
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

        # Glide keeps its profiles here on every platform: upstream passes it
        # every path other than its default. The default on Linux is inside
        # ~/.config/glide, which links to the repository (xdg.configFile below),
        # and the profiles hold logins: `path:.` copies even the ignored files of
        # the repository to the Nix store, which every user can read. On NixOS,
        # the desktopIntegration Feature keeps the directory across boots.
        configPath = ".local/share/glide";

        profiles = {
          dflt = {
            isDefault = true;

            settings = shared.settings // {
              "dotfiles.glide.theme" = config.dotfiles.base.identity.runtime.theme;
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
