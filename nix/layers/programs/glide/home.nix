# Glide, the Browser based on Firefox, from the glide input, with what the
# Browsers based on Firefox share (the values of firefox) and its configuration
# in the working copy of the repository (`config/`). It is a browser Provider,
# and a handler of web pages, whether or not it is selected.
{ config, glide, ... }:
let
  firefox = config.layers.programs.firefox.values;
in
{
  layers.programs.glide.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      shared = firefox.shared pkgs;
      # This Program's configuration in the working copy of the repository, and the
      # same path relative to the home directory, which home.file takes.
      configDirectory = "${config.dotfiles.base.paths.repository}/nix/layers/programs/glide/config";
      homeConfigDirectory = lib.removePrefix "${config.home.homeDirectory}/" configDirectory;
      # Glide's profiles, which hold its logins.
      profilesDirectory = "${config.dotfiles.base.paths.dataHome}/glide";
    in
    {
      imports = [ glide.homeModules.default ];

      config = lib.mkMerge [
        {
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
        }
        (lib.mkIf config.dotfiles.programs.glide.active {
          dotfiles.base.preservation.directories = [ profilesDirectory ];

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
              # the base unit preservation keeps the directory across boots (above).
              # Upstream takes the path relative to the home directory.
              configPath = lib.removePrefix "${config.home.homeDirectory}/" profilesDirectory;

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
        })
      ];
    };
}
