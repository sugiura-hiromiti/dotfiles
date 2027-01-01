# DAW の REAPER の、layout・拡張・preference。
{ reaper-flake, ... }:
{
  layers.programs.reaper.home =
    {
      config,
      lib,
      pkgs,
      reaperAppearance,
      ...
    }:
    {
      imports = [ reaper-flake.homeModules.reaper ];

      options.dotfiles.programs.reaper = {
        jack.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "REAPER に、PipeWire の JACK の library を見せるかどうか。Linux だけで使える。";
        };
        theme = lib.mkOption {
          type = lib.types.enum [
            "smooth6"
            "reaclassical"
          ];
          default = "smooth6";
          description = "使う theme。";
        };
      };

      config.programs.reaper = {
        packages = lib.optional config.dotfiles.programs.reaper.jack.enable pkgs.pipewire.jack;
        layout.docks.bottom = {
          id = 3;
          position = "bottom";
          size = 1000;
        };
        ini.sections.midiedit = {
          window_w = 1100;
          window_h = 1100;
          window_x = 100;
          window_y = 100;
        };
        enable = true;
        extensions = {
          sws.enable = true;
          reapack = {
            enable = true;
            synchronizeOnActivation = true;
            installNewPackagesWhenSynchronizing = false;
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
          appearance.zoomScrollOffset.horizontalZoomCenter =
            reaperAppearance.zoomScrollOffset.zoomCenter.horizontal.editCursor;
          editingBehavior.midiEditor = {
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
              whenSaving.preservePreviouslySavedVersionsOfProjectAsProjectTimestampRppBak = {
                enable = true;
                saveTimestampedBackupsToBackupsProjectSubdirectory = true;
                limitBackupsToMostRecent = {
                  enable = true;
                  count = 30;
                  unit = "copies";
                };
              };
            };
            promptToSaveOnNewProject = true;
            projectSaving.saveFileReferencesWithRelativePathnames = true;
          };
          general = {
            paths.defaultProjectSavePath = "${config.dotfiles.base.paths.workspaceRoot}/reaper";

            startupSettings.showSplashScreenOnStartup = false;
          };
        };
      };
    };
}
