{
  description = "Chubby Hurdles, an Android game, on a PC with keyboard, mouse or gamepad";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system} = rec {
        chubby-hurdles = pkgs.callPackage ./package.nix { };
        default = chubby-hurdles;
      };

      overlays.default = final: _prev: {
        chubby-hurdles = final.callPackage ./package.nix { };
      };

      # programs.chubby-hurdles.enable = true;
      nixosModules.default = import ./nix/module.nix [ "environment" "systemPackages" ];
      homeManagerModules.default = import ./nix/module.nix [ "home" "packages" ];

      checks.${system} = {
        build = self.packages.${system}.default;
        shellcheck = pkgs.runCommand "shellcheck" { } ''
          ${pkgs.shellcheck}/bin/shellcheck ${./chubby-hurdles} ${./make-zip} ${./android/build.sh}
          touch $out
        '';
      };
    };
}
