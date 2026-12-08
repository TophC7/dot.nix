# PolyStrata from source: the strata-poly engine (HIP, RX 7900 GRE = gfx1100) and its
# OpenAI/Anthropic-compatible Python server, run as `polystrata-server --config <json>`.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  makeWrapper,
  python3,
  rocmPackages,
  gpuTargets ? [ "gfx1100" ],
}:
let
  python = python3.withPackages (
    ps: with ps; [
      jinja2
      numpy
      pillow
      psutil
      pyyaml
      regex
      requests
      tqdm
    ]
  );
in
stdenv.mkDerivation {
  pname = "polystrata";
  version = "0.2.20-unstable-2026-12-07";

  # main past poly.12: carries the conversation-cache fix for Qwen4 (#554).
  src = fetchFromGitHub {
    owner = "simplexai-labs";
    repo = "PolyStrata";
    rev = "491871330d1a7310b876d231c2f68f75e749dadc";
    hash = "sha256-HahqRli9naeq/ETqbMXnYPNZtnrQzQqKwnggYWzL0LI=";
  };

  # llama-server's /v1/chat/completions/input_tokens, which Axophyte's chat bot counts with.
  patches = [ ./input-tokens.patch ];

  cmakeDir = "../engine";

  nativeBuildInputs = [
    cmake
    ninja
    makeWrapper
    rocmPackages.clr
  ];

  buildInputs = with rocmPackages; [
    clr
    hipblas
    hipblaslt
    rocblas
  ];

  cmakeFlags = [
    (lib.cmakeBool "STRATA_ENABLE_HIP" true)
    (lib.cmakeBool "STRATA_ENABLE_CUDA" false)
    (lib.cmakeBool "STRATA_BUILD_TESTS" false)
    (lib.cmakeFeature "CMAKE_HIP_COMPILER" "${rocmPackages.clr.hipClangPath}/clang++")
    (lib.cmakeFeature "CMAKE_HIP_ARCHITECTURES" (lib.concatStringsSep ";" gpuTargets))
  ];

  # Upstream assumes one ROCm tree (-isystem <rocm>/include); nixpkgs splits it per library,
  # and some HIP targets include the BLAS headers without linking their CMake targets.
  # CMake seeds CMAKE_HIP_FLAGS from $HIPFLAGS.
  env.HIPFLAGS = lib.concatMapStringsSep " " (p: "-isystem ${p}/include") (
    with rocmPackages;
    [
      hipblas
      hipblas-common
      hipblaslt
      rocblas
    ]
  );

  ninjaFlags = [
    "strata-poly"
    "strata-device"
  ];

  # The picture reader is its own CPU program (AVX2 baseline, no GPU); the server starts it
  # for the first image and feeds its embeddings to the engine.
  postBuild = ''
    cmake -S ../terminal/tools/vision -B vision -G Ninja \
      -DCMAKE_BUILD_TYPE=Release -DSTRATA_PORTABLE=ON
    cmake --build vision --target strata-vision
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 -t $out/libexec/polystrata strata-poly strata-device vision/bin/strata-vision
    mkdir -p $out/share/polystrata
    cp -r ../terminal $out/share/polystrata/terminal

    makeWrapper ${lib.getExe python} $out/bin/polystrata-server \
      --add-flags $out/share/polystrata/terminal/serve/server.py \
      --add-flags "--engine strata" \
      --set PYTHONDONTWRITEBYTECODE 1
    makeWrapper ${lib.getExe python} $out/bin/polystrata-tokenizer \
      --add-flags $out/share/polystrata/terminal/tools/strata_tokenizer.py \
      --set PYTHONDONTWRITEBYTECODE 1

    runHook postInstall
  '';

  passthru = {
    engine = "libexec/polystrata/strata-poly";
    vision = "libexec/polystrata/strata-vision";
  };

  meta = {
    description = "Local MoE inference engine and server (strata-poly, HIP)";
    homepage = "https://github.com/simplexai-labs/PolyStrata";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "polystrata-server";
  };
}
