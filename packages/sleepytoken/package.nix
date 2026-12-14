{
  lib,
  flake,
  rustPlatform,
  fetchFromGitHub,
  git,
  makeWrapper,
  versionCheckHook,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "sleepytoken";
  version = "1.0.4";

  src = fetchFromGitHub {
    owner = "erkamyaman";
    repo = "sleepytoken";
    tag = "v${finalAttrs.version}";
    hash = "sha256-QT+9+KZhVSZ3ru0/wi12sWdkyvtudK2UvKCNS9aXPvE=";
  };

  cargoHash = "sha256-3CnUsTsDqcQq7QjbmUKBiATNghzpYFlSQU1aedAhsdA=";

  nativeBuildInputs = [ makeWrapper ];
  nativeCheckInputs = [ git ];

  postInstall = ''
    wrapProgram "$out/bin/sleepytoken" --prefix PATH : ${lib.makeBinPath [ git ]}
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.category = "Utilities";

  meta = with lib; {
    description = "Run coding agents on ideas from your notes using spare quota";
    homepage = "https://github.com/erkamyaman/sleepytoken";
    changelog = "https://github.com/erkamyaman/sleepytoken/releases/tag/v${finalAttrs.version}";
    license = licenses.mit;
    sourceProvenance = with sourceTypes; [ fromSource ];
    maintainers = with flake.lib.maintainers; [ smdex ];
    mainProgram = "sleepytoken";
    platforms = platforms.linux ++ platforms.darwin;
  };
})
