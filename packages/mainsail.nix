{
  lib,
  buildNpmPackage,
  dart-sass,
  sources,
  zip,
  gnused,
  gnugrep,
  findutils,
  # TODO: extract it to common lib
  prefetch-npm-deps,
  writeShellScriptBin,
  ...
}: let
  mkNpmDepsHashCalculator = src:
    writeShellScriptBin "npm-deps-hash" ''
      echo "\"$(${prefetch-npm-deps}/bin/prefetch-npm-deps ${src}/package-lock.json)\""
    '';
in
  buildNpmPackage {
    pname = "mainsail";

    inherit (sources.mainsail) version src;

    npmDepsHash = import ./_deps-hash/mainsail-npm.nix;

    nativeBuildInputs = [
      zip
      gnused
      gnugrep
      findutils
      dart-sass
    ];

    dontNpmBuild = true;

    # sass-embedded's bundled Dart compiler won't run in the sandbox; use nixpkgs' dart-sass.
    # https://github.com/sass/embedded-host-node/issues/334
    preBuild = ''
      substituteInPlace node_modules/sass-embedded/dist/lib/src/compiler-path.js \
        --replace-fail 'compilerCommand = (() => {' 'compilerCommand = (() => { return ["dart-sass"];'
    '';

    buildPhase = ''
      runHook preBuild

      npx vite build

      runHook postBuild
    '';

    prePatch = ''
      export CYPRESS_INSTALL_BINARY=0
    '';

    postPatch = ''
      grep -l additionalSensors * -R | xargs sed -i 's+additionalSensors = \[+additionalSensors = \["sgp40",+g'
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out/share
      cp -r dist $out/share/mainsail

      runHook postInstall
    '';

    passthru.npmDepsHash = mkNpmDepsHashCalculator sources.mainsail.src;

    meta = with lib; {
      description = "Klipper web interface";
      homepage = "https://docs.mainsail.xyz";
      license = licenses.gpl3Only;
    };
  }
