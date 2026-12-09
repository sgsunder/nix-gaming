# nix-gaming

NixOS and home-manager modules for a gaming PC: Steam, emulators, MangoHud, Polaris streaming, DualSense and Waydroid.

Tuned for AMD GPUs. Requires x86_64-linux and home-manager as a NixOS module.

## Usage

```nix
{
  inputs.gaming.url = "github:sgsunder/nix-gaming";

  # In your NixOS configuration
  imports = [inputs.gaming.nixosModules.default];
  nixpkgs.config.allowUnfree = true;
  my.gaming.user = "alice";
  home-manager.users.alice.imports = [inputs.gaming.homeModules.default];
}
```

## Options

| Option | Default | Purpose |
|---|---|---|
| `my.gaming.user` | required | User that plays games |
| `my.gaming.directory` | `/games` | Libraries and emulator state. Steam and emulator configs are symlinked here |
| `my.gaming.ds5dongle.package` | bundled firmware | Set to `null` to omit `flash-ds5dongle` |
| `my.gaming.polaris.srcHash` | pinned | Override if you override the `polaris` input |
| `my.monitor-resolution.{width,height}` | `null` | Primary monitor |

`overlays.default` provides `ds5dongle`, `dusklight` and `opengoal-launcher`. The modules do not install the last two.

Update pins with `nix run .#update-versions`.
