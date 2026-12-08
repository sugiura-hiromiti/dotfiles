{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  shared = import ../firefox-common.nix { inherit pkgs; };
in
mkProgram {
  inherit config;
  name = "glide";
  description = "Glide Browser";

  # Adds Glide to the Browser choices declared by desktopIntegration.
  imports = [
    {
      options.dotfiles.features.desktopIntegration.browser.provider = lib.mkOption {
        type = lib.types.nullOr (lib.types.enum [ "glide" ]);
      };
    }
  ];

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
        "dotfiles/nix/modules/home/programs/glide/config/tsconfig.json".text = builtins.toJSON {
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

        # TODO: hardcodeされているのを直す
        configPath = "dotfiles/nix/modules/home/programs/glide/config/glide";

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
          source = config.lib.file.mkOutOfStoreSymlink "${config.dotfiles.paths.repository}/nix/modules/home/programs/glide/config";
        };
      };
    };
  };
}
