$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$dist='https://github.com/lukasvisualls-dev/Amber-Lukas/releases/download'
$scriptDir=$PSScriptRoot
$dir=(New-Item -ItemType Directory -Path (Join-Path $pwd 'full-build')).FullName
Push-Location $dir
try {
    curl.exe -fsSL --retry 3 "$dist/v0.2.63/Amber-Lukas-0.2.63-Instalador.exe" -o base.exe
    if($LASTEXITCODE -or (Get-FileHash base.exe).Hash -ne '06e39898064e3048d2d90eacc1a969edc6a12e06ab059ca4a2f02948a285ad63'){throw 'base installer'}
    curl.exe -fsSL --retry 3 "$dist/v0.2.73/Amber-Lukas-0.2.63-para-0.2.73-Win64.zip" -o patch.zip
    $manifest=Get-Content "$scriptDir/earlier.txt"
    if ($LASTEXITCODE -or (Get-FileHash patch.zip).Hash -ne $manifest[3]) {throw 'tested patch'}
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    Add-Type -AssemblyName System.IO.Compression
    $stream=[Reflection.Assembly]::LoadFile("$dir/base.exe").GetManifestResourceStream('game.zip')
    $out=[IO.File]::Create("$dir/content.zip")
    try {$stream.CopyTo($out)} finally {$out.Dispose();$stream.Dispose()}
    $patch=[IO.Compression.ZipFile]::OpenRead("$dir/patch.zip")
    $zip=[IO.Compression.ZipFile]::Open("$dir/content.zip",[IO.Compression.ZipArchiveMode]::Update)
    try {
        foreach($entry in $patch.Entries) {
            $old=$zip.GetEntry($entry.FullName)
            if($old){$old.Delete()}
            $new=$zip.CreateEntry($entry.FullName,[IO.Compression.CompressionLevel]::Optimal)
            $src=$entry.Open();$dest=$new.Open()
            try {$src.CopyTo($dest)} finally {$dest.Dispose();$src.Dispose()}
        }
        if($zip.Entries | Where-Object {$_.FullName -match '(^|/)(LastResort|GirlsFrontline_LastResort)|\.(ucas|utoc|pak)$'}) {throw 'Unexpected external assets'}
    } finally {$zip.Dispose();$patch.Dispose()}
    curl.exe -fsSL --retry 2 https://api.nuget.org/v3-flatcontainer/mono.cecil/0.11.6/mono.cecil.0.11.6.nupkg -o ce.zip
    if($LASTEXITCODE -or (Get-FileHash ce.zip).Hash -ne 'd2a23832aaa948ba9a01acc42b5726e34c5f995958f1b30d45c0e7c70b3a72d5'){throw 'cecil'}
    Expand-Archive ce.zip ce
    Copy-Item ce/lib/net40/Mono.Cecil.dll .
    $csc="$env:windir/Microsoft.NET/Framework64/v4.0.30319/csc.exe"
    Copy-Item "$scriptDir/RepackInstaller.cs" .
    & $csc /nologo /r:Mono.Cecil.dll /out:RepackInstaller.exe RepackInstaller.cs
    if($LASTEXITCODE){throw 'installer builder'}
    $name='Amber-Lukas-0.2.73-Instalador.exe'
    & ./RepackInstaller.exe base.exe content.zip $name
    if($LASTEXITCODE){throw 'installer build'}
    # Exercise the real installer extraction code in a temporary directory, then verify its installed files.
    $setup=[Reflection.Assembly]::LoadFile("$dir/$name")
    $stream=$setup.GetManifestResourceStream('game.zip')
    $sha=(Get-FileHash content.zip).Hash.ToLowerInvariant()
    $bundle=$setup.GetType("Bundle")
    if($bundle) {
        $hashField=$bundle.GetField("Hash",[Reflection.BindingFlags]"Public,NonPublic,Static")
        if($hashField -and $hashField.GetValue($null) -ne $sha) {throw "embedded bundle hash"}
    }
    $root=New-Item -ItemType Directory -Path "$dir/installed"
    $extract=$setup.GetType('Payload').GetMethod('Extract',[Reflection.BindingFlags]'Public,NonPublic,Static')
    if(!$extract){throw 'installer extract API'}
    $progress=[Action[int,string]]{param($p,$t) }
    try {$null=$extract.Invoke($null,@($stream,$root.FullName,$sha,$progress))}
    finally {$stream.Dispose()}
    if((Get-Content "$dir/installed/Amber.version" -Raw).Trim() -ne '0.2.73'){throw 'installed marker'}
    $verified=[Reflection.Assembly]::LoadFile("$dir/installed/AmberUpdate-0.2.73.exe").GetType('InstalledFiles')
    if(!$verified::Valid("$dir/installed")){throw 'installer integrity'}
    $p=Start-Process "$dir/installed/AceShooter.exe" -WorkingDirectory "$dir/installed" -ArgumentList '-batchmode -nographics -logFile setup-check.log' -PassThru
    try {
        Start-Sleep 7
        if($p.HasExited -or !(Test-Path "$dir/installed/setup-check.log") -or (Select-String -Path "$dir/installed/setup-check.log" -Pattern 'Exception:|Failed to load|Could not load|Fatal error' -Quiet)){throw 'installed player'}
    } finally {if(!$p.HasExited){$p.Kill();$p.WaitForExit()}}
    $hash=(Get-FileHash $name).Hash.ToLowerInvariant()
    Write-Host "AMBER_FULL_INSTALLER_VERIFIED $hash"
    gh release upload v0.2.73 "$dir/$name" --repo "$env:GITHUB_REPOSITORY"
    if($LASTEXITCODE){throw 'upload installer'}
    $asset=gh api "repos/$env:GITHUB_REPOSITORY/releases/tags/v0.2.73" | ConvertFrom-Json
    $asset=$asset.assets | Where-Object name -eq $name
    if($asset.digest -ne "sha256:$hash" -or $asset.size -ne (Get-Item $name).Length){throw 'installer upload integrity'}
    Write-Host "AMBER_FULL_INSTALLER_PUBLISHED $($asset.browser_download_url)"
} finally {Pop-Location}
