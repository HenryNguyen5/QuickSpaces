{
  description = "QuickSpaces for macOS";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
      ];
    in
    {
      packages = nixpkgs.lib.genAttrs systems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          release = builtins.fromJSON (builtins.readFile ./release.json);
          bundle = "Applications/QuickSpaces.app";
        in
        rec {
          source = pkgs.stdenv.mkDerivation {
            pname = "quickspaces";
            version = "1.0.0";
            src = ./.;
            buildInputs = [ pkgs.apple-sdk_15 ];
            buildPhase = ''
              mkdir -p "$out/${bundle}/Contents/MacOS"
              cp Info.plist "$out/${bundle}/Contents/"
              $CC -O2 -fobjc-arc -framework Cocoa -framework Carbon -framework ServiceManagement \
                main.m -o "$out/${bundle}/Contents/MacOS/QuickSpaces"
            '';
            dontInstall = true;
            postFixup = ''
              /usr/bin/codesign --force --sign - "$out/${bundle}"
            '';
          };
          default =
            if release == null then
              source
            else
              pkgs.stdenvNoCC.mkDerivation {
                pname = "quickspaces";
                inherit (release) version;
                src = pkgs.fetchurl { inherit (release) url hash; };
                nativeBuildInputs = [ pkgs.unzip ];
                dontUnpack = true;
                dontFixup = true;
                installPhase = ''
                  mkdir -p "$out/Applications"
                  unzip -q "$src" 'QuickSpaces.app/*' -d "$out/Applications"
                '';
              };
        }
      );
    };
}
