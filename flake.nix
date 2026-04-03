{
  description = "antibox — a window manager for X11 and Wayland";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    fenix = {
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rust-manifest = {
      url = "https://static.rust-lang.org/dist/channel-rust-1.80.1.toml";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, fenix, rust-manifest }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];

      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

      mkRustToolchain = system:
        (fenix.packages.${system}.fromManifestFile rust-manifest).withComponents [
          "cargo"
          "clippy"
          "rust-src"
          "rustc"
          "rustfmt"
        ];

      x11Inputs = pkgs: with pkgs; [ libxcb freetype fontconfig ];

      waylandInputs = pkgs:
        (x11Inputs pkgs)
        ++ (with pkgs; [ wlroots_0_19 wayland libxkbcommon ]);

      mkAntibox = { system, withWayland ? false }:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          rustToolchain = mkRustToolchain system;
          rustPlatform = pkgs.makeRustPlatform {
            cargo = rustToolchain;
            rustc = rustToolchain;
          };
          features = if withWayland then [ "wayland" ] else [ ];
        in
        rustPlatform.buildRustPackage {
          pname = if withWayland then "antibox-wayland" else "antibox";
          version = "1.3.0";

          src = ./.;

          cargoLock.lockFile = ./Cargo.lock;

          buildFeatures = features;
          checkFeatures = features;

          nativeBuildInputs = with pkgs; [ pkg-config ];
          buildInputs = if withWayland then waylandInputs pkgs else x11Inputs pkgs;

          postInstall = ''
            install -Dm644 ${./defaults.toml} $out/share/antibox/defaults.toml
            mkdir -p $out/share/antibox/themes
            cp -r ${./share/themes}/. $out/share/antibox/themes/
          '';

          meta = {
            description = if withWayland then
              "A window manager for X11 and Wayland (wlroots backend)"
            else
              "A stacking window manager for X11";
            license = pkgs.lib.licenses.gpl3Only;
            platforms = pkgs.lib.platforms.linux;
            mainProgram = if withWayland then "antibox-wayland" else "antibox";
          };
        };
    in
    {
      packages = forAllSystems (system: rec {
        antibox = mkAntibox { inherit system; };
        antibox-wayland = mkAntibox { inherit system; withWayland = true; };
        default = antibox;
      });

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.antibox}/bin/antibox";
        };
        wayland = {
          type = "app";
          program = "${self.packages.${system}.antibox-wayland}/bin/antibox-wayland";
        };
        settings = {
          type = "app";
          program = "${self.packages.${system}.antibox}/bin/antibox-settings";
        };
      });

      devShells = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          rustToolchain = mkRustToolchain system;
        in
        {
          default = pkgs.mkShell {
            name = "antibox";

            nativeBuildInputs = [
              rustToolchain
              pkgs.pkg-config
              pkgs.rust-analyzer
            ];

            buildInputs = waylandInputs pkgs;

            RUST_SRC_PATH = "${rustToolchain}/lib/rustlib/src/rust/library";
          };
        });
    };
}
