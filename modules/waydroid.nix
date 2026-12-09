{
  self,
  inputs,
  ...
}: {
  # First-time setup:
  #   sudo waydroid init -f
  #   sudo systemctl start waydroid-container
  #   waydroid session start
  #   sudo waydroid-script (Android 13 > Install > libndk or libhoudini)
  # Verify ARM translation:
  #   waydroid shell getprop ro.product.cpu.abilist
  # Sideload APK:
  #   waydroid app install <path/to/app.apk>

  flake.modules.nixos.gaming = {
    config,
    pkgs,
    lib,
    ...
  }: {
    virtualisation.waydroid = {
      enable = true;
      package = pkgs.waydroid-nftables;
    };

    networking.firewall.trustedInterfaces = ["waydroid0"];

    environment.systemPackages = [pkgs.wl-clipboard];
  };
}
