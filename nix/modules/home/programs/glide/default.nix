{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.glide;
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

  options.ff2mpv = shared.ff2mpv.options;

  always = {
    dotfiles = {
      browserProviders = {
        glide = {
          command = lib.escapeShellArg (lib.getExe config.programs.glide-browser.finalPackage);
        };
      };
      handlerProviders.glide = {
        desktopId = "glide.desktop";
        mimeTypes.browser = shared.mimeTypes;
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
              "dotfiles.glide.theme" = config.dotfiles.runtime.theme;
            };

            extensions = {
              force = true;
              packages = shared.extensions ++ lib.optional cfg.ff2mpv.enable shared.ff2mpv.addon;
            };
          };
        };

        nativeMessagingHosts = lib.optional cfg.ff2mpv.enable shared.ff2mpv.nativeMessagingHost;
      };
    };

    xdg = {
      configFile = lib.mkMerge [
        {
          "glide" = {
            source = config.lib.file.mkOutOfStoreSymlink configDirectory;
          };
        }
        (lib.mkIf cfg.ff2mpv.enable (shared.ff2mpv.configFile cfg.ff2mpv.player))
      ];
    };
  };
}
