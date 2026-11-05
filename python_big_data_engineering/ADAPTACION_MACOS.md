# Adaptación de la guía de Windows a macOS

Cambios aplicados a la preparación del entorno de la Clase 18 (la teoría no cambia).

## Comandos

| Windows (PowerShell) | macOS (zsh) |
|---|---|
| `py -3.12 --version` | `python3.12 --version` |
| `py -3.12 -m venv .venv` | `python3.12 -m venv .venv` |
| `.venv\Scripts\Activate.ps1` | `source .venv/bin/activate` |
| `mkdir clase_18\teoria` | `mkdir -p clase_18/teoria` |
| `pip freeze \| Out-File -Encoding utf8 requirements.txt` | `pip freeze > requirements.txt` |
| `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` | No hace falta |

## Herramientas

| Herramienta | Windows | macOS |
|---|---|---|
| Python 3.12 | Instalador de python.org (con `py` launcher) | `brew install python@3.12` |
| Git | git-scm.com | Ya incluido (Apple Git) |
| Autenticación GitHub | Navegador o Personal Access Token | `gh auth login` (HTTPS) |
| Alias de Microsoft Store | Desactivar `python.exe` y `python3.exe` | No aplica |

## Ficheros

- **`.gitignore`:** se sustituye `Thumbs.db`, `ehthumbs.db` y `desktop.ini` por `.DS_Store` y `._*`.
- **`.vscode/settings.json`:** `terminal.integrated.defaultProfile.windows: PowerShell` pasa a `terminal.integrated.defaultProfile.osx: zsh`.
- **`README.md` común:** "Windows 11 · PowerShell" pasa a "macOS · zsh" con los comandos de arriba.

## Atajos de VS Code

| Windows | macOS |
|---|---|
| `Ctrl+Shift+P` | `Cmd+Shift+P` |
| `Ctrl+Shift+X` | `Cmd+Shift+X` |

## Recrear el entorno en otro equipo Mac

```bash
git pull
python3.12 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```
