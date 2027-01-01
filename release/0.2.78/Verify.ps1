$ErrorActionPreference="Stop"
$dir=(Get-Location).Path
$root="$dir\game"
curl.exe -fsSL --retry 3 'https://github.com/lukasvisualls-dev/Amber-Lukas/releases/download/v0.2.63/Amber-Lukas-0.2.63-Instalador.exe' -o base.exe
if ((Get-FileHash base.exe).Hash -ne '06e39898064e3048d2d90eacc1a969edc6a12e06ab059ca4a2f02948a285ad63'){throw 'Base'}
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$installer=[Reflection.Assembly]::LoadFile("$dir\base.exe")
$archive=$installer.GetManifestResourceStream('game.zip')
$dest=[IO.File]::Create("$dir\game.zip")
$archive.CopyTo($dest)
$dest.Close()
$archive.Close()
[IO.Compression.ZipFile]::ExtractToDirectory("$dir\game.zip",$root)
$legacy=[Reflection.Assembly]::LoadFile("$root\AmberUpdate-0.2.63.exe").GetType('Updater')
$file="$dir\delta.zip"
$size=(Get-Item $file).Length
$sha=(Get-FileHash $file).Hash.ToLowerInvariant()
$manifest=$legacy::Parse("Amber-Lukas-Win64`n0.2.78`n$size`n$sha`n")
$items=$legacy::Verify($file,"$dir\stage",$manifest)
$legacy::Install($root,"$dir\stage","$dir\old",$items)
$new=[Reflection.Assembly]::LoadFile("$root\AmberUpdate-0.2.78.exe")
$valid=$new.GetType('InstalledFiles')
if(!$valid::Valid($root)){throw 'hash'}
Write-Host "Installed and verified"
function RunAmber([string] $marker){
$log="$root\amber-verify.log"
$proc=Start-Process -FilePath "$root\AceShooter.exe" -ArgumentList "-batchmode -nographics -amber078-test -logFile amber-verify.log" -WorkingDirectory $root -PassThru
try {
 for ($i=0; $i -lt 60; $i++) {
   Start-Sleep -Seconds 1
   if($proc.HasExited){break}
   if ((Test-Path $log) -and (Select-String $marker $log -Quiet)){Start-Sleep -Seconds 3;break}
 }
 $results=Get-Content $log
 $results | Select-Object -First 32
 $results | Select-Object -Last 32
 $results | Select-String -Pattern 'Exception|AMBER_068_|LastResort|Failed to load' | Select-Object -First 20
 if($proc.HasExited -or !($results -match $marker) -or ($results -match 'MissingMethodException|TypeLoadException|InvalidProgramException|BadImageFormatException|NullReferenceException|IndexOutOfRangeException|MissingFieldException')){throw 'Unity module'}
} finally {if(!$proc.HasExited){$proc.Kill();$proc.WaitForExit()}}


}
RunAmber "AMBER_078_HOME_OK"


foreach($name in "AmberModes","AmberResistance"){
 $path="$root\AceShooter_Data\Managed\$name.dll"
 $bytes=[IO.File]::ReadAllBytes($path)
 if([Text.Encoding]::ASCII.GetString($bytes) -match 'OpenModule|LaunchArgs|GameWindow|Acquire74|LegacyIntegration|LastResort016|Bridge68'){throw "launcher found"}
 foreach ($offset in 0,1){if([Text.Encoding]::Unicode.GetString($bytes,$offset,($bytes.Length-$offset)) -match 'LastResort|Last Resort|OperacaoResistencia'){throw "external game found"}}
}
Write-Host 'AMBER_SPLIT_OK'
