{
  self,
  inputs,
  ...
}: {
  # Keyboard shortcuts:
  # Mangohud: ShiftR + F12 to toggle visibility

  flake.modules.nixos.gaming = {
    config,
    pkgs,
    lib,
    ...
  }: let
    ntsyncAvailable = lib.versionAtLeast config.boot.kernelPackages.kernel.version "6.14";
    mangohud_config = pkgs.callPackage ./_mangohud.nix {inherit ntsyncAvailable;};
    gamingEnvVariables =
      {
        AMD_VULKAN_ICD = "RADV";
        MANGOHUD_CONFIGFILE = "${mangohud_config}";
        MESA_GLSL_CACHE_MAX_SIZE = "8G";
        MESA_SHADER_CACHE_MAX_SIZE = "16G";
        PROTON_ENABLE_WAYLAND = "1";
        PROTON_FSR4_UPGRADE = "1";
      }
      // lib.optionalAttrs ntsyncAvailable {
        PROTON_USE_NTSYNC = "1";
        PROTON_USE_WOW64 = "1";
      };
  in {
    imports = [inputs.nix-gaming.nixosModules.platformOptimizations];

    options.my.gaming = {
      user = lib.mkOption {
        type = lib.types.str;
        description = "User that plays games";
      };
      directory = lib.mkOption {
        type = lib.types.str;
        default = "/games";
        description = "Root of game libraries and emulator state";
      };
    };

    options.my.monitor-resolution = with lib; {
      width = mkOption {
        type = types.nullOr types.int;
        default = null;
        description = "Primary gaming monitor width";
      };
      height = mkOption {
        type = types.nullOr types.int;
        default = null;
        description = "Primary gaming monitor height";
      };
    };

    config = {
      # System tuning
      # Release RLIMIT_MEMLOCK (useful for rpcs3)
      security.pam.loginLimits = [
        {
          domain = "*";
          type = "hard";
          item = "memlock";
          value = "unlimited";
        }
        {
          domain = "*";
          type = "soft";
          item = "memlock";
          value = "unlimited";
        }
      ];

      boot.kernel.sysctl = {
        # Swap is zram only, so compressing idle anonymous pages is cheaper than evicting file cache
        "vm.swappiness" = 100;
        # No readahead clustering for zram, pages are not seek-bound
        "vm.page-cluster" = 0;
        # Disable proactive background memory compaction, a known source of periodic frame-time spikes
        "vm.compaction_proactiveness" = 0;
        # Allow a thread waiting on a page lock to skip ahead of repeated lockers
        # "vm.page_lock_unfairness" = 1;  # Disabled - May improve framepacing but at the expense of raw FPS
      };

      boot.kernelModules = lib.optional ntsyncAvailable "ntsync";

      services.udev.packages = with pkgs;
        [
          via
        ]
        ++ lib.optional ntsyncAvailable (pkgs.writeTextFile {
          name = "ntsync-udev-rules";
          text = ''KERNEL=="ntsync", MODE="0660", TAG+="uaccess"'';
          destination = "/etc/udev/rules.d/70-ntsync.rules";
        });

      # Steam
      hardware.steam-hardware.enable = true;

      programs.steam = {
        enable = true;
        dedicatedServer.openFirewall = true;
        # extest.enable = true;
        platformOptimizations.enable = true;
        protontricks.enable = true;
        remotePlay.openFirewall = true;
        package = pkgs.steam.override {
          extraEnv =
            {
              GAMEMODERUN = "1";
              MANGOHUD = "1";
            }
            // gamingEnvVariables;
        };
        extraPackages = with pkgs; [
          hidapi
          obs-studio-plugins.obs-vkcapture
        ];
        extraCompatPackages = with pkgs; [
          proton-ge-bin
          proton-cachyos-bin
        ];
      };

      programs.gamemode = {
        enable = true;
        enableRenice = true;
        settings.general = {
          desiredgov = "performance";
          desiredprof = "performance";
          inhibit_screensaver = 1;
          ioprio = 0;
          renice = 10;
        };
      };

      users.users."${config.my.gaming.user}".extraGroups = ["gamemode"];

      # Packages
      environment.systemPackages = with pkgs; [
        dualsensectl
        haruna
        heroic
        mangohud
        mesa-demos
        pcsx2
        rpcs3
        ryubing
        unigine-heaven
        unigine-superposition
        vesktop
        via
        vkbasalt
        vulkan-tools
        # rusty-psn
        # inputs.nix-gaming.packages."${pkgs.stdenv.hostPlatform.system}".mo2installer
        inputs.volt-gui.packages."${pkgs.stdenv.hostPlatform.system}".volt-gui
      ];

      environment.variables = gamingEnvVariables;
    };
  };

  flake.modules.homeManager.gaming = {
    config,
    osConfig,
    pkgs,
    lib,
    ...
  }: {
    config = {
      programs.obs-studio = {
        enable = true;
        plugins = [pkgs.obs-studio-plugins.obs-vkcapture];
      };

      programs.lutris = {
        enable = true;
        steamPackage = lib.mkForce osConfig.programs.steam.package;
      };
    };
  };
}
