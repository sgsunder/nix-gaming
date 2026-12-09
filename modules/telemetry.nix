{self, ...}: {
  flake.modules.nixos.gaming = {
    config,
    pkgs,
    lib,
    ...
  }: {
    config = lib.mkIf config.services.telegraf.enable {
      services.telegraf.extraConfig.inputs = {
        amd_rocm_smi = [
          {bin_path = lib.getExe pkgs.rocmPackages.rocm-smi;}
        ];
        linux_cpu = [
          {metrics = ["cpufreq"];}
        ];
      };
    };
  };
}
