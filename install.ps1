param(
    [string]$Version = $env:VERSION,
    [string]$Binary = "",
    [switch]$NoModifyPath,
    [switch]$Help
)

$ErrorActionPreference = "Stop"

$App = "tefy"
$ReleasesRepo = "RaBYho/tefy-code-releases"
$InstallDir = Join-Path $env:USERPROFILE ".tefy\bin"

if ($Help) {
    Write-Host @"
Installateur Tefy Code (Windows PowerShell)

Utilisation : install.ps1 [options]

Options :
    -Version <tag>     Installer une version précise (ex. tefy-v0.1.0)
    -Binary <chemin>   Installer depuis un binaire local au lieu de télécharger
    -NoModifyPath      Ne pas modifier le PATH utilisateur
    -Help              Afficher cette aide

Exemples :
    irm https://raw.githubusercontent.com/$ReleasesRepo/main/install.ps1 | iex
    .\install.ps1 -Binary packages\cli\dist\cli-windows-x64\bin\tefy.exe
"@
    exit 0
}

function Get-TefyTarget {
    $rawArch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()
    switch ($rawArch) {
        "arm64" { $arch = "arm64" }
        "x64"   { $arch = "x64" }
        default { throw "Architecture non prise en charge : $rawArch" }
    }

    if ($arch -eq "x64") {
        $hasAvx2 = $false
        try {
            $sig = '[DllImport("kernel32.dll")] public static extern bool IsProcessorFeaturePresent(int ProcessorFeature);'
            $type = Add-Type -MemberDefinition $sig -Name "TefyCpuCheck" -Namespace "TefyInstall" -PassThru
            $hasAvx2 = $type::IsProcessorFeaturePresent(40)
        } catch {
            $hasAvx2 = $false
        }
        if (-not $hasAvx2) {
            return "windows-x64-baseline"
        }
    }

    return "windows-$arch"
}

function Test-TefyChecksum {
    param(
        [string]$ArchivePath,
        [string]$ArchiveName,
        [string]$ChecksumsPath
    )

    $expected = $null
    foreach ($line in Get-Content -Path $ChecksumsPath) {
        $parts = ($line -split '\s+', 2)
        if ($parts.Length -eq 2) {
            $name = $parts[1].TrimStart('*')
            if ($name -eq $ArchiveName) {
                $expected = $parts[0].ToLowerInvariant()
                break
            }
        }
    }

    if (-not $expected) {
        throw "Somme de contrôle introuvable pour $ArchiveName dans checksums.txt"
    }

    $actual = (Get-FileHash -Path $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $expected) {
        throw "Échec de la vérification SHA-256 pour $ArchiveName (attendu : $expected, reçu : $actual)"
    }
}

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
$TargetExe = Join-Path $InstallDir "$App.exe"

if ($Binary) {
    if (-not (Test-Path -Path $Binary -PathType Leaf)) {
        throw "Binaire introuvable : $Binary"
    }
    Write-Host "Installation de $App depuis : $Binary" -ForegroundColor DarkGray
    Copy-Item -Path $Binary -Destination $TargetExe -Force
} else {
    $Target = Get-TefyTarget
    $ArchiveName = "$App-$Target.zip"
    if ($Version) {
        $BaseUrl = "https://github.com/$ReleasesRepo/releases/download/$Version"
        Write-Host "Installation de $App (version $Version, $Target)…" -ForegroundColor DarkGray
    } else {
        $BaseUrl = "https://github.com/$ReleasesRepo/releases/latest/download"
        Write-Host "Installation de la dernière version de $App ($Target)…" -ForegroundColor DarkGray
    }

    $TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("tefy_install_" + [System.Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null
    try {
        $ArchivePath = Join-Path $TmpDir $ArchiveName
        $ChecksumsPath = Join-Path $TmpDir "checksums.txt"

        try {
            Invoke-WebRequest -Uri "$BaseUrl/$ArchiveName" -OutFile $ArchivePath -UseBasicParsing
        } catch {
            throw "Impossible de télécharger $BaseUrl/$ArchiveName. Consultez https://github.com/$ReleasesRepo/releases"
        }

        Invoke-WebRequest -Uri "$BaseUrl/checksums.txt" -OutFile $ChecksumsPath -UseBasicParsing
        Test-TefyChecksum -ArchivePath $ArchivePath -ArchiveName $ArchiveName -ChecksumsPath $ChecksumsPath

        Expand-Archive -Path $ArchivePath -DestinationPath $TmpDir -Force
        $ExtractedExe = Join-Path $TmpDir "$App.exe"
        if (-not (Test-Path -Path $ExtractedExe -PathType Leaf)) {
            throw "Binaire $App.exe introuvable dans l'archive $ArchiveName."
        }
        Move-Item -Path $ExtractedExe -Destination $TargetExe -Force
    } finally {
        Remove-Item -Path $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

$PathUpdated = $false
if (-not $NoModifyPath) {
    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $Segments = if ($UserPath) { $UserPath -split ';' | Where-Object { $_ -ne "" } } else { @() }
    if ($Segments -notcontains $InstallDir) {
        $NewPath = (@($Segments) + $InstallDir) -join ';'
        [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
        $env:Path = "$env:Path;$InstallDir"
        $PathUpdated = $true
        Write-Host "Ajouté au PATH utilisateur : $InstallDir" -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "▀▀█▀▀       ▄▀▀                   █      "
Write-Host "  █   █▀▀█ ▀█▀ █  █  █▀▀▀ █▀▀█ █▀▀█ █▀▀█ "
Write-Host "  █   █▀▀▀  █  █▄▄█  █    █  █ █  █ █▀▀▀ "
Write-Host "  ▀   ▀▀▀▀  ▀  ▀▀▀█  ▀▀▀▀ ▀▀▀▀ ▀▀▀▀ ▀▀▀▀ " -NoNewline
Write-Host "▀" -ForegroundColor DarkYellow
Write-Host ""
Write-Host "Tefy Code est installé dans $InstallDir"
Write-Host ""
if ($PathUpdated) {
    Write-Host "Ouvrez un nouveau terminal pour recharger le PATH." -ForegroundColor DarkGray
}
Write-Host "cd <projet>   # Ouvrir votre projet"
Write-Host "tefy          # Lancer Tefy Code (connexion OAuth au 1er lancement)"
Write-Host ""
Write-Host "Releases : https://github.com/$ReleasesRepo/releases" -ForegroundColor DarkGray
Write-Host ""
