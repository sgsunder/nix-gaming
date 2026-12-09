{
  self,
  inputs,
  lib,
  ...
}: {
  imports = [inputs.flake-parts.flakeModules.modules];

  systems = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];

  flake = {
    nixosModules.default = self.modules.nixos.gaming;
    homeModules.default = self.modules.homeManager.gaming;
    overlays.default = final: prev: {
      ds5dongle = final.callPackage ../pkgs/ds5dongle {};
      dusklight = final.callPackage ../pkgs/dusklight {};
      opengoal-launcher = final.callPackage ../pkgs/opengoal-launcher {};
    };
  };

  perSystem = {
    pkgs,
    system,
    ...
  }: {
    packages =
      lib.filterAttrs
      (_name: drv: lib.meta.availableOn pkgs.stdenv.hostPlatform drv)
      (self.overlays.default pkgs pkgs);

    formatter = pkgs.alejandra;

    apps.update-versions = {
      type = "app";
      meta.description = "Refresh pinned external sources in versions/*.json";
      program = lib.getExe (pkgs.writeShellApplication {
        name = "update-versions";
        runtimeInputs = with pkgs; [python3 nix git nix-prefetch nix-prefetch-git nix-prefetch-github];
        text = ''
          VERSIONS_DIR="$(git rev-parse --show-toplevel)/versions"
          export VERSIONS_DIR
          exec python3 ${../scripts}/update-versions.py "$@"
        '';
      });
    };
  };
}
