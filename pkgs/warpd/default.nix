{
  stdenv,
  lib,
  fetchFromGitHub,
  pkgs,
}:
let
  warpd = stdenv.mkDerivation rec {
    pname = "warpd";
    version = "1.3.5-osx-dbg";

    src = fetchFromGitHub {
      owner = "janmejay";
      repo = "warpd";
      rev = "80a22be90bee44debee6137e2c5f9ebec49f7260";
      hash = "sha256-RXJ4CY1qbZ9ePhYMecAFPBrgSzpxem5cvkdVa3qLu6Y=";
    };

    buildInputs = with pkgs; [
      apple-sdk
    ];

    buildPhase = ''
      PREFIX=${placeholder "out"} DESTDIR="" make
    '';

    installPhase = ''
      install -D -m755 bin/warpd $out/bin/warpd
    '';

    enableParallelBuilding = true;


    meta = with lib; {
      description = "A modal keyboard driven interface for mouse manipulation.";
      license = licenses.mit;
      maintainers = with maintainers; [peterhoeg];
      platforms = platforms.darwin;
    };
  };
in
warpd
