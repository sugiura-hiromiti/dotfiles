{
  config,
  lib,
  reaperAppearance,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "reaper";
  description = "repository-managed REAPER configuration";
  imports = [
    ./lua-lsp.nix
    ./actions.nix
    ./which-key.nix
    ./smooth6.nix
    # ./reaclassical.nix
  ];
  options.packages = lib.mkOption {
    type = lib.types.listOf lib.types.package;
    default = [ ];
    description = "Packages whose libraries only REAPER finds, such as PipeWire's JACK libraries.";
  };
  implementation = {
    programs = {
      reaper = {
        inherit (config.dotfiles.programs.reaper) packages;
        layout = {
          docks = {
            bottom = {
              id = 3;
              position = "bottom";
              size = 1000;
            };
          };
        };
        ini = {
          sections = {
            midiedit = {
              window_w = 1100;
              window_h = 1100;
              window_x = 100;
              window_y = 100;
            };
          };
        };
        enable = true;
        extensions = {
          sws = {
            enable = true;
          };
          reapack = {
            enable = true;
            synchronizeOnActivation = true;
            installNewPackagesWhenSynchronizing = false;
            repositories = [ ];
          };
        };
        preferences = {
          plugIns = {
            autoDockNewFxChainWindows = true;
            onlyAllowOneFxChainWindowAtATime = {
              enable = true;
              openTrackFxWindowOnTrackSelectionChange = true;
              onlyIfAnyFxWindowIsOpen = true;
            };
          };
          appearance = {
            zoomScrollOffset = {
              horizontalZoomCenter = reaperAppearance.zoomScrollOffset.zoomCenter.horizontal.editCursor;
            };
          };
          editingBehavior = {
            midiEditor = {
              oneMidiEditorPer = "project";
              behaviorForOpenItemsInBuiltInMidiEditor = "openAllMidiInTheProject";
              makeAllMidiItemsEditableByDefaultIfTheyAreVisibleInTheEditor = false;
              whenUsingOneMidiEditorPerProject = {
                selectionIsLinkedToVisibility = true;
                closeEditorWhenTheActiveItemIsDeletedInTheArrangeView = false;
                activeMidiItemFollowsSelectionChangesInArrangeView = {
                  enable = true;
                  type = "mediaItem";
                };
                selectionIsLinkedToEditability = true;
              };
            };
          };
          project = {
            backups = {
              autoSave = {
                autoSaveUnsavedProjectsToTemporaryFile = true;
                autoSaveInterval = {
                  minutes = 5;
                  mode = "whenNotRecording";
                };
                autoSaveToTimestampedFileInProjectDirectory = {
                  enable = true;
                  saveAutoSavedProjectBackupsToAutoSavesProjectSubdirectory = true;
                  limitAutoSavedBackupsToMostRecent = {
                    enable = true;
                    count = 30;
                    unit = "copies";
                  };
                };
              };
              whenSaving = {
                preservePreviouslySavedVersionsOfProjectAsProjectTimestampRppBak = {
                  enable = true;
                  saveTimestampedBackupsToBackupsProjectSubdirectory = true;
                  limitBackupsToMostRecent = {
                    enable = true;
                    count = 30;
                    unit = "copies";
                  };
                };
              };
            };
            promptToSaveOnNewProject = true;
            projectSaving = {
              saveFileReferencesWithRelativePathnames = true;
            };
          };
          general = {
            paths = {
              defaultProjectSavePath = "${config.dotfiles.base.paths.workspaceRoot}/reaper";
            };

            startupSettings = {
              showSplashScreenOnStartup = false;
            };
          };
        };
      };
    };
  };
}
