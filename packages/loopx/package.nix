{
  lib,
  python3,
  fetchPypi,
  versionCheckHook,
  versionCheckHomeHook,
}:

python3.pkgs.buildPythonApplication rec {
  pname = "loopx";
  version = "2.4.2";
  pyproject = true;

  # PyPI distributions include the validated chat frontend required at build time.
  src = fetchPypi {
    inherit pname version;
    hash = "sha256-+uJJocWhv4/Nk1eMlGJzJl9QofaUmu8Kfpp2/08UtB8=";
  };

  build-system = with python3.pkgs; [
    setuptools
  ];

  dependencies = [ ];

  pythonImportsCheck = [ "loopx" ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    versionCheckHook
    versionCheckHomeHook
  ];
  versionCheckProgramArg = [ "--version" ];

  passthru.category = "Workflow & Project Management";

  meta = with lib; {
    description = "Lightweight Loop Engineering control plane for long-running agent goals";
    homepage = "https://github.com/huangruiteng/loopx";
    changelog = "https://github.com/huangruiteng/loopx/releases/tag/v${version}";
    license = licenses.mit;
    sourceProvenance = with sourceTypes; [ fromSource ];
    mainProgram = "loopx";
    platforms = platforms.all;
  };
}
