#!/bin/bash
# Paso 7: settings.json de VS Code para macOS
mkdir -p ~/SparkLocal/workspace/.vscode
cat > ~/SparkLocal/workspace/.vscode/settings.json <<'JSON'
{
  "python.defaultInterpreterPath": "${workspaceFolder}/.venv/bin/python",
  "python.terminal.activateEnvironment": true,
  "jupyter.notebookFileRoot": "${workspaceFolder}",
  "terminal.integrated.env.osx": {
    "JAVA_HOME": "${env:HOME}/SparkLocal/jdk-17",
    "SPARK_HOME": "${env:HOME}/SparkLocal/spark",
    "SPARK_LOCAL_DIRS": "${env:HOME}/SparkLocal/tmp",
    "COURSIER_CACHE": "${env:HOME}/SparkLocal/tools/cache/coursier",
    "PYSPARK_PYTHON": "${env:HOME}/SparkLocal/workspace/.venv/bin/python",
    "PYSPARK_DRIVER_PYTHON": "${env:HOME}/SparkLocal/workspace/.venv/bin/python",
    "PATH": "${env:HOME}/SparkLocal/jdk-17/bin:${env:HOME}/SparkLocal/spark/bin:${env:HOME}/SparkLocal/tools:${env:PATH}"
  }
}
JSON
echo "== settings.json creado =="
ls -la ~/SparkLocal/workspace/.vscode
cat ~/SparkLocal/workspace/.vscode/settings.json
