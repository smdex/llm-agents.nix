{
  lib,
  mkUpdater,
  flake,
  stdenv,
  buildNpmPackage,
  fetchFromGitHub,
  rustPlatform,
  makeWrapper,
  nodejs,
  codex,
  versionCheckHook,
}:

let
  versionData = builtins.fromJSON (builtins.readFile ./hashes.json);
  pname = "oh-my-codex";
  inherit (versionData)
    version
    rev
    hash
    cargoHash
    npmDepsHash
    ;

  src = fetchFromGitHub {
    owner = "smdex";
    repo = "oh-my-codex";
    inherit rev hash;
  };

  nodePlatformMap = {
    x86_64-linux = "linux";
    aarch64-linux = "linux";
    x86_64-darwin = "darwin";
    aarch64-darwin = "darwin";
  };

  nodeArchMap = {
    x86_64-linux = "x64";
    aarch64-linux = "arm64";
    x86_64-darwin = "x64";
    aarch64-darwin = "arm64";
  };

  system = stdenv.hostPlatform.system;
  nodePlatform = nodePlatformMap.${system} or (throw "Unsupported system for ${pname}: ${system}");
  nodeArch = nodeArchMap.${system} or (throw "Unsupported architecture for ${pname}: ${system}");

  mkNativeBinary =
    cargoPackage: binaryName:
    rustPlatform.buildRustPackage {
      pname = binaryName;
      inherit version src cargoHash;

      cargoBuildFlags = [
        "--package"
        cargoPackage
      ];

      cargoInstallFlags = [
        "--path"
        "."
        "--bin"
        binaryName
      ];

      doCheck = false;

      meta = with lib; {
        description = "Native sidecar for ${pname}";
        homepage = "https://github.com/smdex/oh-my-codex";
        changelog = "https://github.com/smdex/oh-my-codex/commits/${rev}";
        license = licenses.mit;
        sourceProvenance = with sourceTypes; [ fromSource ];
        maintainers = with flake.lib.maintainers; [ smdex ];
        mainProgram = binaryName;
        platforms = platforms.unix;
      };
    };

  exploreHarness = mkNativeBinary "omx-explore-harness" "omx-explore-harness";
  sparkShell = mkNativeBinary "omx-sparkshell" "omx-sparkshell";
in
buildNpmPackage {
  npmDepsFetcherVersion = 2;
  inherit
    pname
    version
    src
    npmDepsHash
    ;

  makeCacheWritable = true;
  npmFlags = [ "--ignore-scripts" ];

  nativeBuildInputs = [ makeWrapper ];

  buildPhase = ''
    runHook preBuild
    npm run build
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    root=$out/share/oh-my-codex
    mkdir -p $out/bin $root $root/src

    cp -r dist skills prompts templates package.json Cargo.toml Cargo.lock crates $root/
    cp -r src/scripts $root/src/
    cp -r plugins $root/
    install -Dm644 .agents/plugins/marketplace.json $root/.agents/plugins/marketplace.json

    npm prune --omit=dev
    cp -r node_modules $root/
    patchShebangs $root

    install -Dm755 ${exploreHarness}/bin/omx-explore-harness \
      $root/bin/omx-explore-harness

    cat > $root/bin/omx-explore-harness.meta.json <<META
    {
      "binaryName": "omx-explore-harness",
      "platform": "${nodePlatform}",
      "arch": "${nodeArch}",
      "strategy": "nix-packaged"
    }
    META

    install -Dm755 ${sparkShell}/bin/omx-sparkshell \
      $root/bin/native/${nodePlatform}-${nodeArch}/omx-sparkshell

    makeWrapper ${lib.getExe nodejs} $out/bin/omx \
      --add-flags "$root/dist/cli/omx.js" \
      --prefix PATH : ${lib.makeBinPath [ codex ]}

    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];
  versionCheckProgramArg = [ "--version" ];
  postInstallCheck = ''
    ${lib.getExe nodejs} --input-type=module -e '
      import assert from "node:assert/strict";
      import { resolvePackagedOmxMarketplace } from "'"$out"'/share/oh-my-codex/dist/cli/plugin-marketplace.js";
      assert.ok(await resolvePackagedOmxMarketplace(process.argv[1]));
    ' "$out/share/oh-my-codex"
  '';

  passthru = {
    category = "AI Coding Agents";
    updater = mkUpdater { kind = "script"; };
    native = {
      inherit exploreHarness sparkShell;
    };
  };

  meta = with lib; {
    description = "Multi-agent orchestration layer for OpenAI Codex CLI";
    homepage = "https://github.com/smdex/oh-my-codex";
    changelog = "https://github.com/smdex/oh-my-codex/commits/${rev}";
    license = licenses.mit;
    sourceProvenance = with sourceTypes; [ fromSource ];
    maintainers = with flake.lib.maintainers; [ smdex ];
    mainProgram = "omx";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
  };
}
