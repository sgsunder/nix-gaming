{
  description = "NixOS and home-manager modules for a gaming PC";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    nix-gaming = {
      url = "github:fufexan/nix-gaming";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
    polaris = {
      url = "github:papi-ux/polaris/v1.4.14-beta.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    volt-gui = {
      url = "github:keygenesis/volt-gui-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake {inherit inputs;} (inputs.import-tree ./modules);
}
