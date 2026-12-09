{
  self,
  inputs,
  ...
}: {
  flake.modules.nixos.gaming = {
    config,
    pkgs,
    lib,
    ...
  }: let
    cfg = config.my.gaming.ds5dongle;
    # Flashes the DS5Dongle firmware onto a Pico 2 W that is in BOOTSEL mode.
    flash-ds5dongle =
      pkgs.writeShellApplication {
        name = "flash-ds5dongle";
        runtimeInputs = with pkgs; [coreutils util-linux];
        text = ''
          firmware="${cfg.package}/ds5dongle.uf2"

          mountpoint="$(findmnt -nro TARGET -S LABEL=RP2350 | head -n1 || true)"
          if [ -z "$mountpoint" ]; then
            echo "error: no mounted Pico 2 W found (RP2350 BOOTSEL volume)." >&2
            echo "Hold the BOOTSEL button while connecting the Pico 2 W, wait for it to mount, then re-run this command." >&2
            exit 1
          fi

          echo "Installing firmware into $mountpoint ..."
          if cp "$firmware" "$mountpoint/ds5dongle.uf2"; then
            true
          else
            echo "cp reported an error but this is expected." >&2
          fi
          sync 2>/dev/null || true

          echo "Done. The Pico 2 W will reboot into the ds5-bridge firmware."
        '';
      }
      // {custom = true;};
  in {
    options.my.gaming.ds5dongle.package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = pkgs.callPackage ../pkgs/ds5dongle {};
      defaultText = lib.literalExpression "pkgs.callPackage ./pkgs/ds5dongle {}";
      description = "DS5Dongle firmware, null to omit the flashing script";
    };

    config = {
      environment.systemPackages = lib.optional (cfg.package != null) flash-ds5dongle;

      # Grant local user uaccess to the DualSense HID node so the config tool can talk to the dongle without root.
      # Sony VID 0x054c, DualSense 0x0ce6, DualSense Edge 0x0df2.
      # Touchpad rules keep it from moving the desktop cursor.
      services.udev.extraRules = ''
        KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="054c", ATTRS{idProduct}=="0ce6", TAG+="uaccess"
        KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="054c", ATTRS{idProduct}=="0df2", TAG+="uaccess"
        ATTRS{name}=="Sony Interactive Entertainment Wireless Controller Touchpad", ENV{LIBINPUT_IGNORE_DEVICE}="1"
        ATTRS{name}=="Sony Interactive Entertainment DualSense Wireless Controller Touchpad", ENV{LIBINPUT_IGNORE_DEVICE}="1"
        ATTRS{name}=="Wireless Controller Touchpad", ENV{LIBINPUT_IGNORE_DEVICE}="1"
        ATTRS{name}=="DualSense Wireless Controller Touchpad", ENV{LIBINPUT_IGNORE_DEVICE}="1"
      '';
    };
  };
}
