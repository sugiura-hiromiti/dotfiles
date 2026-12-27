# このリポジトリが設定する REAPER。reaper-flake の input にある、
# 上流の module を使う。この file には、entry と、layout・拡張・
# preference がある。Lua の型・action・leader key・theme は、
# この directory のほかの file が足す。
{ reaper-flake, ... }:
{
  layers.programs.reaper.home =
    {
      config,
      lib,
      reaperAppearance,
      ...
    }:
    {
      imports = [ reaper-flake.homeModules.reaper ];

      options.dotfiles.programs.reaper = {
        packages = lib.mkOption {
          type = lib.types.listOf lib.types.package;
          default = [ ];
          description = "Packages whose libraries only REAPER finds, such as PipeWire's JACK libraries.";
        };
        theme = lib.mkOption {
          type = lib.types.enum [
            "smooth6"
            "reaclassical"
          ];
          default = "smooth6";
          description = "The theme of REAPER: Smooth 6 (`smooth6.nix`) or ReaClassical (`reaclassical.nix`).";
        };
      };

      config = lib.mkIf config.dotfiles.programs.reaper.active {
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
    };
}
