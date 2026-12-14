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
  version = "1.1.0";

  src = fetchFromGitHub {
    owner = "erkamyaman";
    repo = "sleepytoken";
    tag = "v${finalAttrs.version}";
    hash = "sha256-JQuJSQbfMRe2nM0eQFWZzxfEXUpfTrYu4SaBxGO7jYI=";
  };

  cargoHash = "sha256-CBrj/FZfA5+a8LwR3dJSAU7O7pWuAE3i2+Z94X7NFlM=";

  nativeBuildInputs = [ makeWrapper ];
  nativeCheckInputs = [ git ];

  postInstall = ''
    wrapProgram "$out/bin/sleepytoken" --prefix PATH : ${lib.makeBinPath [ git ]}
  '';

  # Unit tests (init::tests::format_show_*) assume a user home environment
  # and fail in the build sandbox; the CLI is covered by versionCheckHook.
  doCheck = false;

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
