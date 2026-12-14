{
  lib,
  stdenv,
  flake,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  openssl,
  zstd,
  perl,
  lld,
  formatelf,
  versionCheckHook,
  versionCheckHomeHook,
}:

rustPlatform.buildRustPackage rec {
  pname = "cass";
  version = "0.12.0";

  src = fetchFromGitHub {
    owner = "Dicklesworthstone";
    repo = "coding_agent_session_search";
    tag = "v${version}";
    hash = "sha256-8bVmjffA6aE7kGFIIAjwnxcQ/UkipxBF6g0SI9+OWbM=";
  };

  cargoHash = "sha256-4jdgatp6z8Qwhyf3LEob0IA7HdVbvnnJu6W/ounr3/Q=";

  # frankensearch (git dep in 0.12.0) declares workspace member
  # tools/optimize_params with a path dependency (../../../fast_cmaes) that
  # escapes its git tree, which breaks `cargo metadata` and therefore
  # vendoring; drop that member from a writable copy of the staging tree
  # before running the vendor tool. It is a dev tool, not a dependency of the
  # crates cass builds. No-op for lockfiles without that workspace.
  cargoDeps =
    (rustPlatform.fetchCargoVendor {
      inherit src;
      hash = cargoHash;
      name = "cass-${version}-vendor";
    }).overrideAttrs
      (_old: {
        buildCommand = ''
          patchedStaging="$TMPDIR/vendor-staging"
          mkdir -p "$patchedStaging"
          cp -r "$vendorStaging"/. "$patchedStaging"/
          chmod -R u+w "$patchedStaging"
          find "$patchedStaging/git" -maxdepth 2 -name Cargo.toml \
            -exec sed -i '/"tools\/optimize_params"/d' {} +
          fetch-cargo-vendor-util create-vendor "$patchedStaging" "$out"
          frankentorchKernel=$(find "$out" -path '*/frankentorch-kernel-cpu-*/src/lib.rs' -print -quit)
          test -n "$frankentorchKernel"
          sed -i '/if std::arch::is_x86_feature_detected!("avx512vnni")/i\        #[cfg(any())]' "$frankentorchKernel"
          sed -i '/target_feature(enable = "avx512vnni,avx512bw,avx512f")/i\#[cfg(any())]' "$frankentorchKernel"
        '';
      });

  nativeBuildInputs = [
    pkg-config
    perl
    lld
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [ formatelf ];
  buildInputs = [
    openssl
    zstd
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [ stdenv.cc.cc.lib ];

  # Upstream requires nightly Rust. RUSTC_BOOTSTRAP enables the one nightly
  # asupersync feature needed by the locked dependency graph on nixpkgs Rust.
  env.RUSTC_BOOTSTRAP = 1;

  # Only ship the user-facing binary; upstream's other binaries are test tools.
  cargoBuildFlags = [
    "--bin"
    "cass"
  ];

  # Upstream's integration suite requires local coding-agent history and a
  # writable home directory, neither of which is available in the Nix sandbox.
  doCheck = false;

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    versionCheckHook
    versionCheckHomeHook
  ];

  passthru.category = "Memory & Code Intelligence";

  meta = with lib; {
    description = "Search local coding agent session history across providers";
    homepage = "https://github.com/Dicklesworthstone/coding_agent_session_search";
    changelog = "https://github.com/Dicklesworthstone/coding_agent_session_search/releases/tag/v${version}";
    license = licenses.mit;
    sourceProvenance = with sourceTypes; [ fromSource ];
    maintainers = with flake.lib.maintainers; [ smdex ];
    mainProgram = "cass";
    platforms = platforms.all;
  };
}
