# Tefy Code — Releases & Installateur

Ce dépôt héberge uniquement les binaires compilés et les scripts d’installation officiels de **Tefy Code**.

## Installation

### Linux / macOS / Git Bash
```bash
curl -fsSL https://raw.githubusercontent.com/RaBYho/tefy-code-releases/main/install | bash
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/RaBYho/tefy-code-releases/main/install.ps1 | iex
```

Les binaires sont installés dans `~/.tefy/bin` (Linux/macOS) ou `%USERPROFILE%\.tefy\bin` (Windows), avec vérification SHA-256 via `checksums.txt`.

## Lancer Tefy Code
```bash
cd <votre-projet>
tefy
```

La connexion OAuth Tefy API s’effectue automatiquement au premier lancement.
