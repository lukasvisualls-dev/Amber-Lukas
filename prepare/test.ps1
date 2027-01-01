$ErrorActionPreference="Stop"
if (!$env:GITHUB_ACTIONS -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted') {throw "Hosted Windows only"}
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.IO.Compression
$dir=(Get-Location).Path
$root=Join-Path $env:ProgramFiles 'Amber Lukas'
if(Test-Path $root){throw 'Need a clean machine'}
$patch=Join-Path $dir 'dist\Amber-Lukas-0.2.60-Dados-Win64.zip'
$assistant=[Reflection.Assembly]::LoadFile("$dir\dist\Amber-Lukas-0.2.60-Atualizar.exe")
$migrate=$assistant.GetType('Migration')
$testFiles=$assistant.GetType('InstalledFiles')
function Assert-Amber($ok,$name) {if(!$ok){throw "Failed $name"};Write-Host "PASS $name"}
foreach($i in 1..1024){
  try{$null=$assistant.ManifestModule.ResolveMember(0x0a000000+$i)}
  catch{if($_.Exception.GetBaseException() -is [System.ArgumentOutOfRangeException]){break};throw}
}
Write-Host "PASS .NET dependencies resolved"
foreach($v in @('56','58')){
 Copy-Item -Path "$dir\base$v" -Destination $root -Recurse
 $old=[Reflection.Assembly]::LoadFile("$dir\base$v\AmberUpdate-0.2.$v.exe")
 $type=$old.GetType("Updater")
 $type::Root=$root
 $transition="$dir\dist\Amber-Lukas-0.2.$v-para-0.2.60-Win64.zip"
 $size=(Get-Item $transition).Length
 $sha=(Get-FileHash $transition).Hash.ToLowerInvariant()
 $m=$type::Parse("Amber-Lukas-Win64`n0.2.60`n$size`n$sha`n")
 Assert-Amber ($type::Decide($m) -eq 'new 0.2.60') "0.2.$v detects 0.2.60"
 $files=$type::Verify($transition,"$dir\stage$v",$m)
 $brand=$old.GetType('Branding')
 $brand::Apply("$dir\stage$v\AceShooter.exe","$root\Amber.ico")
 $previous=(Get-FileHash "$root\AceShooter.exe").Hash
 $flags=[Reflection.BindingFlags]'NonPublic,Static'
 $relaunch=$type.GetMethod('Relaunch',$flags)
 $script:invoked=$false
 $callback=[Action]{
   $script:invoked=$true
   $relaunch.Invoke($null,$null)
   throw 'Unexpected early process state'
 }
 try{$type::Install($root,"$dir\stage$v","$dir\old$v",$files,$callback)}catch{Write-Host "Legacy returned" $_.Exception.GetBaseException().Message}
 Assert-Amber $script:invoked "0.2.$v entered legacy relaunch"
 Assert-Amber ((Get-FileHash "$root\AceShooter.exe").Hash -eq $previous) "original player restored"
 Assert-Amber ($migrate::CheckBase($root) -eq "0.2.$v") 'old marker restored'
 $app=$null
 for($i=0;$i -lt 100;$i++){
  $app=Get-Process -Name 'Amber-Lukas-0.2.60-Atualizar' -ErrorAction SilentlyContinue|Where-Object {$_.MainWindowHandle -ne 0}|Select-Object -First 1
  if($app){break}
  Start-Sleep -Milliseconds 150
 }
 Assert-Amber ($null -ne $app) 'assistant window opened'
 Assert-Amber ((Get-FileHash $app.Path).Hash -eq (Get-FileHash $assistant.Location).Hash) 'assistant SHA-256'
 $null=$app.CloseMainWindow()
 Assert-Amber ($app.WaitForExit(8000)) 'assistant cancel'
 $folder="$root\.amber-stage-test$v"
 New-Item -Type Directory -Path $folder |Out-Null
 $migrate::ApplyPackage($root,$folder,$patch)
 Assert-Amber ($migrate::CheckBase($root) -eq '0.2.60') 'new version saved'
 Assert-Amber ($testFiles::Valid($root)) 'all installed content'
 $next=[Reflection.Assembly]::Load([IO.File]::ReadAllBytes("$root\AmberUpdate-0.2.60.exe"))
 $newtype=$next.GetType("Updater")
 $checked=$next.GetType("InstalledFiles")
 $live=$newtype::Parse("Amber-Lukas-Win64`n0.2.60`n")
 Assert-Amber ($newtype::Decide($live) -eq 'ok') 'no repeated offer'
 Assert-Amber ($checked::Valid($root)) 'reopened updater integrity'
 [IO.File]::AppendAllText("$root\AceShooter_Data\level6","invalid")
 Assert-Amber (!$checked::Valid($root)) 'modified mission detected'
 Move-Item -Path $root -Destination "$dir\checked$v"
}
curl.exe -fsSL --retry 3 "https://github.com/lukasvisualls-dev/Amber-Lukas/releases/download/v0.2.59/Amber-Lukas-0.2.59-Dados-Win64.zip" -o previous.zip
if((Get-FileHash previous.zip).Hash -ne '62762723a838730f5a88d15f91164c1c7d163b60838e893e1f92c74cf0bc7090'){throw 'base digest'}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive=[Reflection.Assembly]::LoadFile("$dir\base58.exe").GetManifestResourceStream('game.zip')
$dest=[IO.File]::Create("$dir\base.zip")
$archive.CopyTo($dest);$dest.Close();$archive.Close()
[IO.Compression.ZipFile]::ExtractToDirectory("$dir\base.zip",$root)
Expand-Archive -Path previous.zip -DestinationPath $root -Force
$legacy=[Reflection.Assembly]::LoadFile("$root\AmberUpdate-0.2.59.exe").GetType("Updater")
$file="$dir\dist\Amber-Lukas-0.2.59-para-0.2.60-Win64.zip"
$size=(Get-Item $file).Length
$sha=(Get-FileHash $file).Hash.ToLowerInvariant()
$manifest=$legacy::Parse("Amber-Lukas-Win64`n0.2.60`n$size`n$sha`n")
$items=$legacy::Verify($file,"$dir\stage59",$manifest)
$legacy::Install($root,"$dir\stage59","$dir\old59",$items)
Assert-Amber ($checked::Valid($root)) 'incremental 59 to 60 content'
$proc=Start-Process -FilePath "$root\AceShooter.exe" -ArgumentList '-batchmode -nographics -logFile amber-verify.log' -WorkingDirectory $root -PassThru
Start-Sleep -Seconds 12
$results=Get-Content "$root\amber-verify.log"
$results | Select-String 'Initialize engine|Exception|Could not load|MissingMethod' | Select-Object -First 15
Assert-Amber (!$proc.HasExited -and !($results -match 'MissingMethodException|TypeLoadException|InvalidProgramException|BadImageFormatException')) 'Unity startup'
