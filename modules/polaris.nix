{inputs, ...}: {
  # Configure via Web UI at http://localhost:47990/

  flake.modules.nixos.gaming = {
    config,
    lib,
    ...
  }: {
    # nixpkgs ships an unrelated music server module under the same option path
    disabledModules = ["services/misc/polaris.nix"];
    imports = [inputs.polaris.nixosModules.polaris];

    options.my.gaming.polaris.srcHash = lib.mkOption {
      type = lib.types.str;
      default = (lib.importJSON ../versions/polaris.json).hash;
      description = "Hash of the polaris source including submodules";
    };

    config = {
      nixpkgs.overlays = [
        inputs.polaris.overlays.default
        # Upstream session scripts trip info-level shellcheck findings (SC2030/SC2031)
        (final: prev: {
          writeShellApplication = args:
            prev.writeShellApplication (args
              // lib.optionalAttrs (lib.hasPrefix "polaris-" (args.name or "")) {
                excludeShellChecks = (args.excludeShellChecks or []) ++ ["SC2030" "SC2031"];
              });
        })
        # Upstream overlay hardcodes cudaSupport (NVIDIA-only)
        # Flake input lacks submodules, which Nix cannot fetch (unreachable nested rev)
        (final: prev: {
          polaris-stream =
            (prev.polaris-stream.override {
              cudaSupport = false;
              # nixpkgs removed pcre (EOL), upstream still lists it
              pcre = final.pcre2;
              polarisSrc = final.fetchFromGitHub {
                owner = "papi-ux";
                repo = "polaris";
                inherit (inputs.polaris) rev;
                hash = config.my.gaming.polaris.srcHash;
                fetchSubmodules = true;
              };
            }).overrideAttrs (old: {
              # Upstream only adds vulkan-headers under cudaSupport, cmake requires them regardless
              buildInputs = old.buildInputs ++ [final.vulkan-headers];
              # Ships a raw bin/polaris-gamescope-session that clashes with the HM module's wrapped one
              meta = old.meta // {priority = (old.meta.priority or 5) + 5;};
            });
        })
      ];

      services.polaris = {
        enable = true;
        users = [config.my.gaming.user];
      };
    };
  };

  flake.modules.homeManager.gaming = {
    imports = [
      # Upstream hardcodes pkgs.steam, shadowing the system wrapper (and its compat tools) in PATH
      ({
          osConfig,
          pkgs,
          ...
        } @ args:
          inputs.polaris.homeModules.polaris (args
            // {
              pkgs = pkgs // {steam = osConfig.programs.steam.package;};
            }))
    ];

    services.polaris = {
      enable = true;
      # Steam Deck OLED
      width = 1280;
      height = 800;
      refresh = 90;
    };
  };
}
