param([switch]$Live)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ErrorActionPreference = 'Stop'
$dist='https://github.com/lukasvisualls-dev/Amber-Lukas/releases/download'
curl.exe -fsSL --retry 3 "$dist/v0.2.71/Amber-Lukas-0.2.68-para-0.2.71-Win64.zip" -o base.zip
if ((Get-FileHash base.zip).Hash -ne '21689a5f8d4a9c7db800ae5aca160b842dac9fd8c9b31208edfd37c7779a3c43') { throw 'base' }
Expand-Archive base.zip stage
$old = [Reflection.Assembly]::LoadFile("$pwd\stage\AmberUpdate-0.2.71.exe").GetType('Updater')
$m = $old::Parse([IO.File]::ReadAllText("$PSScriptRoot\delta.txt"))
if ($Live) {
    for ($i=0; $i -lt 20; $i++) {
        try {
            $channel=$old::ReadChannel()
            if ($old::Decide($channel) -eq 'new 0.2.72') {break}
        } catch {Write-Warning $_}
        Start-Sleep 10
    }
    if ($i -eq 20) {throw '0.2.72 not visible'}
    $m=$channel
    Write-Host 'Live menu read the 0.2.72 channel'
}
if ($old::Decide($m) -ne 'new 0.2.72' -or $m.Link -ne "$dist/v0.2.72/Amber-Lukas-0.2.71-para-0.2.72-Win64.zip") {throw 'wrong route'}
$open = $old.GetMethod('Open',[Reflection.BindingFlags]'Static,NonPublic')
for ($i=0; $i -lt 5; $i++) {
    try {
        $resp=$open.Invoke($null,@([string]$m.Link,$true))
        break
    } catch {if ($i -eq 4) {throw}; Start-Sleep 5}
}
try { $old::Download($resp.GetResponseStream(),"$pwd\check.zip",$m) } finally {$resp.Close()}
if ((Get-FileHash check.zip).Hash -ne (Get-Content "$PSScriptRoot\delta.txt")[3]) {throw 'Downloaded package mismatch'}
$files=$old::Verify("$pwd\check.zip","$pwd\received",$m)
if ($files.Count -ne 8) {throw 'missing files'}
Write-Host "AMBER_PUBLIC_072 $($m.Link) verified=$($files.Count)"
