{
  writeText,
  lib,
  ntsyncAvailable,
}:
writeText "mangohud.conf" ''
  round_corners=10
  background_alpha=0.6
  background_color=000000

  font_size=24
  text_color=FFFFFF
  position=top-left

  no_display
  gpu_stats
  gpu_load_change
  gpu_load_value=50,90
  gpu_load_color=FFFFFF,FFAA7F,CC0000
  gpu_temp
  gpu_color=2E9762

  cpu_stats
  cpu_load_change
  cpu_load_value=50,90
  cpu_load_color=FFFFFF,FFAA7F,CC0000
  cpu_temp
  cpu_color=2E97CB

  vram
  vram_color=AD64C1
  ram
  ram_color=C26693

  fps
  frame_timing
  engine_version
  engine_color=EB5B5B
  vulkan_driver
  ${lib.optionalString ntsyncAvailable "winesync"}
''
