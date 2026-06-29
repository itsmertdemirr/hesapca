[CmdletBinding()]
param(
    [string]$Owner = 'itsmertdemirr',
    [string]$RepositoryName = 'hesapca',
    [ValidateSet('public', 'private')]
    [string]$Visibility = 'public',
    [string]$Description = 'Hesapca - KOBI ve esnaflar icin cevrimdisi Flutter on muhasebe uygulamasi.',
    [switch]$SkipValidation,
    [switch]$ForceExistingRepository
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "[OK] $Message" -ForegroundColor Green
}

function Refresh-ProcessPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"

    $commonPaths = @(
        "$env:ProgramFiles\Git\cmd",
        "$env:ProgramFiles\GitHub CLI",
        "${env:ProgramFiles(x86)}\Git\cmd",
        "${env:ProgramFiles(x86)}\GitHub CLI"
    )

    foreach ($path in $commonPaths) {
        if ($path -and (Test-Path $path) -and -not (($env:Path -split ';') -contains $path)) {
            $env:Path = "$env:Path;$path"
        }
    }
}

function Ensure-WindowsCommand {
    param(
        [Parameter(Mandatory = $true)][string]$CommandName,
        [Parameter(Mandatory = $true)][string]$WingetId,
        [Parameter(Mandatory = $true)][string]$DisplayName
    )

    if (Get-Command $CommandName -ErrorAction SilentlyContinue) {
        Write-Success "$DisplayName bulundu."
        return
    }

    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $winget) {
        throw "$DisplayName bulunamadi ve WinGet kullanilamiyor. Once $DisplayName kurun, sonra BAT dosyasini yeniden calistirin."
    }

    Write-Step "$DisplayName kuruluyor"
    & winget install --id $WingetId --source winget --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) {
        throw "$DisplayName kurulumu basarisiz oldu. WinGet cikis kodu: $LASTEXITCODE"
    }

    Refresh-ProcessPath
    if (-not (Get-Command $CommandName -ErrorAction SilentlyContinue)) {
        throw "$DisplayName kuruldu ancak bu pencere PATH degisikligini goremedi. Pencereyi kapatip GITHUBA_YUKLE.bat dosyasini yeniden acin."
    }
    Write-Success "$DisplayName kuruldu."
}

function Invoke-Checked {
    param(
        [Parameter(Mandatory = $true)][string]$Command,
        [Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments
    )

    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & $Command @Arguments
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }

    if ($exitCode -ne 0) {
        throw "Komut basarisiz oldu: $Command $($Arguments -join ' ') (cikis kodu: $exitCode)"
    }
}

function Invoke-Probe {
    param(
        [Parameter(Mandatory = $true)][string]$Command,
        [Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments
    )

    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = @(& $Command @Arguments 2>&1)
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }

    return [PSCustomObject]@{
        ExitCode = $exitCode
        Output = $output
    }
}

function Get-ProbeText {
    param($Probe)
    return (($Probe.Output | ForEach-Object { $_.ToString() }) -join "`n").Trim()
}

function Test-AllowedRepositoryPath {
    param([string]$Path)

    $normalized = $Path.Replace('\', '/')
    while ($normalized.StartsWith('./')) {
        $normalized = $normalized.Substring(2)
    }
    $normalized = $normalized.TrimStart('/')

    $allowedDirectories = @(
        'lib', 'android', 'ios', 'test', '.github', 'docs', 'assets', 'scripts'
    )
    $allowedFiles = @(
        'pubspec.yaml', 'pubspec.lock', 'analysis_options.yaml', '.metadata',
        '.gitignore', '.gitattributes', 'README.md', 'CHANGELOG.md',
        'PRIVACY.md', 'SECURITY.md', 'LICENSE', 'CONTRIBUTING.md',
        'GITHUBA_YUKLE.bat'
    )

    if ($allowedFiles -contains $normalized) {
        return $true
    }
    foreach ($directory in $allowedDirectories) {
        if ($normalized -eq $directory -or $normalized.StartsWith("$directory/")) {
            return $true
        }
    }
    return $false
}

try {
    $projectRoot = Split-Path -Parent $PSScriptRoot
    Set-Location $projectRoot

    Write-Host 'Hesapca GitHub yukleme araci' -ForegroundColor Magenta
    Write-Host "Proje: $projectRoot"
    Write-Host "Hedef: https://github.com/$Owner/$RepositoryName"

    Refresh-ProcessPath
    Ensure-WindowsCommand -CommandName 'git' -WingetId 'Git.Git' -DisplayName 'Git'
    Ensure-WindowsCommand -CommandName 'gh' -WingetId 'GitHub.cli' -DisplayName 'GitHub CLI'

    if (-not $SkipValidation) {
        if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
            throw 'Flutter PATH uzerinde bulunamadi. Flutter komutlari terminalde calisir hale geldikten sonra yeniden deneyin. Acil durumda BAT dosyasini "hesapca public skip" parametreleriyle calistirabilirsiniz.'
        }

        Write-Step 'Flutter bagimliliklari cozuluyor'
        Invoke-Checked flutter pub get

        Write-Step 'Statik analiz calistiriliyor'
        Invoke-Checked flutter analyze --no-fatal-infos --no-fatal-warnings

        Write-Step 'Testler calistiriliyor'
        Invoke-Checked flutter test
        Write-Success 'Flutter kalite kontrolleri tamamlandi.'
    }
    else {
        Write-Host '[UYARI] Flutter analiz ve testleri atlandi.' -ForegroundColor Yellow
    }

    Write-Step 'GitHub hesabi dogrulaniyor'

    $clearedTokenNames = @()
    foreach ($tokenName in @('GH_TOKEN', 'GITHUB_TOKEN')) {
        if (Test-Path "Env:$tokenName") {
            Remove-Item "Env:$tokenName" -ErrorAction SilentlyContinue
            $clearedTokenNames += $tokenName
        }
    }
    if ($clearedTokenNames.Count -gt 0) {
        Write-Host "[UYARI] Sinirli ortam tokenlari bu islem icin devre disi birakildi: $($clearedTokenNames -join ', ')" -ForegroundColor Yellow
        Write-Host '[BILGI] GitHub CLI tarayici oturumu kullanilacak.' -ForegroundColor DarkGray
    }

    $authStatus = Invoke-Probe gh auth status --active --hostname github.com
    if ($authStatus.ExitCode -ne 0) {
        Write-Host 'GitHub oturumu bulunamadi. Tarayici ile giris baslatiliyor.' -ForegroundColor Yellow
        Write-Host 'Tarayicida itsmertdemirr hesabini secip yetkilendirmeyi tamamlayin.' -ForegroundColor Yellow
        Invoke-Checked gh auth login --hostname github.com --git-protocol https --web --scopes repo,workflow
        $authStatus = Invoke-Probe gh auth status --active --hostname github.com
    }

    if ($authStatus.ExitCode -ne 0) {
        throw "GitHub CLI oturumu dogrulanamadi.`n$(Get-ProbeText $authStatus)"
    }

    $authText = Get-ProbeText $authStatus
    if ($authText -notmatch '(?i)(^|[^a-z])workflow([^a-z]|$)') {
        Write-Host 'GitHub Actions dosyalari icin workflow yetkisi ekleniyor.' -ForegroundColor Yellow
        Invoke-Checked gh auth refresh --hostname github.com --scopes repo,workflow --clipboard
    }

    Invoke-Checked gh auth setup-git

    $userProbe = Invoke-Probe gh api user --jq .login
    if ($userProbe.ExitCode -ne 0) {
        Write-Host 'GitHub API oturumu yenileniyor.' -ForegroundColor Yellow
        Invoke-Checked gh auth login --hostname github.com --git-protocol https --web --scopes repo,workflow
        Invoke-Checked gh auth setup-git
        $userProbe = Invoke-Probe gh api user --jq .login
    }

    $authenticatedOwner = (Get-ProbeText $userProbe).Trim()
    if ($userProbe.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace($authenticatedOwner)) {
        throw "GitHub kullanici adi okunamadi.`n$(Get-ProbeText $userProbe)"
    }

    if ($authenticatedOwner -ine $Owner) {
        $switchProbe = Invoke-Probe gh auth switch --hostname github.com --user $Owner
        if ($switchProbe.ExitCode -eq 0) {
            $userProbe = Invoke-Probe gh api user --jq .login
            $authenticatedOwner = (Get-ProbeText $userProbe).Trim()
        }
    }

    if ($authenticatedOwner -ine $Owner) {
        throw "Aktif GitHub hesabi '$authenticatedOwner'. Hedef hesap '$Owner'. 'gh auth login --hostname github.com --web' komutuyla $Owner hesabina giris yapin."
    }
    Write-Success "GitHub hesabi: $authenticatedOwner"

    Write-Step 'Yerel Git deposu hazirlaniyor'
    if (-not (Test-Path '.git')) {
        Invoke-Checked git init
    }
    Invoke-Checked git branch -M main

    $gitNameProbe = Invoke-Probe git config user.name
    if ($gitNameProbe.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace((Get-ProbeText $gitNameProbe))) {
        Invoke-Checked git config user.name 'Mert Demir'
    }

    $gitEmailProbe = Invoke-Probe git config user.email
    if ($gitEmailProbe.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace((Get-ProbeText $gitEmailProbe))) {
        Invoke-Checked git config user.email 'itsmertdemirr@users.noreply.github.com'
    }

    $headProbe = Invoke-Probe git rev-parse --verify HEAD
    if ($headProbe.ExitCode -eq 0) {
        Invoke-Checked git reset --mixed HEAD
    }

    $publishPaths = @(
        'lib', 'android', 'ios', 'test', '.github', 'docs', 'assets', 'scripts',
        'pubspec.yaml', 'pubspec.lock', 'analysis_options.yaml', '.metadata',
        '.gitignore', '.gitattributes', 'README.md', 'CHANGELOG.md',
        'PRIVACY.md', 'SECURITY.md', 'LICENSE', 'CONTRIBUTING.md',
        'GITHUBA_YUKLE.bat'
    )

    foreach ($path in $publishPaths) {
        if (Test-Path $path) {
            # -A must be passed explicitly. Otherwise PowerShell may interpret
            # it as an abbreviation of this function's -Arguments parameter.
            Invoke-Checked -Command 'git' -Arguments @('add', '-A', '--', $path)
        }
    }

    $trackedFiles = @(& git ls-files)
    $unexpectedFiles = @($trackedFiles | Where-Object { -not (Test-AllowedRepositoryPath $_) })
    if ($unexpectedFiles.Count -gt 0) {
        $list = $unexpectedFiles -join "`n - "
        throw "Yayin listesi disinda izlenen dosyalar bulundu:`n - $list`nGuvenlik icin yukleme durduruldu."
    }

    $stagedFiles = @(& git diff --cached --name-only)
    if ($stagedFiles.Count -eq 0) {
        Write-Host 'Yeni commit gerektiren degisiklik bulunmadi.' -ForegroundColor Yellow
    }
    else {
        $versionMatch = Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*([^+\s]+)' | Select-Object -First 1
        if (-not $versionMatch -or $versionMatch.Matches.Count -eq 0) {
            throw 'pubspec.yaml icindeki surum okunamadi.'
        }
        $version = $versionMatch.Matches[0].Groups[1].Value
        Invoke-Checked git commit -m "release: Hesapca v$version"
        Write-Success "Commit olusturuldu: Hesapca v$version"
    }

    $fullRepository = "$Owner/$RepositoryName"
    $remoteUrl = "https://github.com/$fullRepository.git"

    Write-Step 'GitHub deposu kontrol ediliyor'
    $repositoryProbe = Invoke-Probe gh repo view $fullRepository --json name
    $repositoryExists = $repositoryProbe.ExitCode -eq 0

    if (-not $repositoryExists) {
        $visibilityFlag = if ($Visibility -eq 'private') { '--private' } else { '--public' }
        Write-Step "GitHub deposu olusturuluyor: $fullRepository"
        $createProbe = Invoke-Probe gh repo create $fullRepository $visibilityFlag --description $Description
        if ($createProbe.ExitCode -ne 0) {
            $createDetails = Get-ProbeText $createProbe
            if ($createDetails -match 'Resource not accessible by personal access token|createRepository') {
                throw "Depo olusturma sinirli token tarafindan reddedildi. 'gh auth refresh -h github.com -s repo,workflow --clipboard' komutunu calistirip BAT dosyasini yeniden acin.`n$createDetails"
            }
            throw "GitHub deposu olusturulamadi.`n$createDetails"
        }
        $createProbe.Output | ForEach-Object { Write-Host $_ }
    }
    else {
        Write-Host "Depo zaten var; guncellenecek: $fullRepository" -ForegroundColor Yellow
    }

    $remoteProbe = Invoke-Probe git remote get-url origin
    if ($remoteProbe.ExitCode -eq 0) {
        Invoke-Checked git remote set-url origin $remoteUrl
    }
    else {
        Invoke-Checked git remote add origin $remoteUrl
    }

    if ($ForceExistingRepository) {
        $fetchProbe = Invoke-Probe git fetch origin main --prune
        if ($fetchProbe.ExitCode -ne 0) {
            Write-Host '[UYARI] Uzak main dali bulunamadi; ilk push olarak devam ediliyor.' -ForegroundColor Yellow
        }
        Invoke-Checked git push --force-with-lease -u origin main
    }
    else {
        $pushProbe = Invoke-Probe git push -u origin main
        if ($pushProbe.ExitCode -ne 0) {
            $pushDetails = Get-ProbeText $pushProbe
            throw "GitHub push reddedildi. Uzak depoda farkli bir gecmis olabilir. Yeni depo adi kullanin veya bilincli olarak PowerShell scriptini -ForceExistingRepository ile calistirin.`n$pushDetails"
        }
        $pushProbe.Output | ForEach-Object { Write-Host $_ }
    }

    $topicProbe = Invoke-Probe gh repo edit $fullRepository --add-topic flutter --add-topic dart --add-topic accounting --add-topic offline-first --add-topic android --add-topic ios
    if ($topicProbe.ExitCode -ne 0) {
        Write-Host '[UYARI] Depo etiketleri eklenemedi; yukleme tamamlandi.' -ForegroundColor Yellow
    }

    Write-Success "Yukleme tamamlandi: https://github.com/$fullRepository"
    Write-Step 'GitHub deposu tarayicida aciliyor'
    $webProbe = Invoke-Probe gh repo view $fullRepository --web
    if ($webProbe.ExitCode -ne 0) {
        Start-Process "https://github.com/$fullRepository"
    }

    exit 0
}
catch {
    Write-Host "`n[HATA] $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'Dosyalariniz silinmedi. Hatayi giderip GITHUBA_YUKLE.bat dosyasini yeniden acabilirsiniz.' -ForegroundColor Yellow
    exit 1
}
