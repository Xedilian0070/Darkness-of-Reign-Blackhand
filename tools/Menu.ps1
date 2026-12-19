$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
. (Join-Path $PSScriptRoot 'Common.ps1')
try {
 Assert-GameClosed
 $game = Get-GameFolder
 if (!$game) {exit 0}
 $bank=Join-Path $game 'dark\shell\SOUNDS.FTG'
 $backup=$bank+'.Blackhands-original'
 $state=$bank+'.Blackhands-sha256'
 $known='7980d9b09b9315bd975263bb46221fdaf79973f5cf527eed69651bef5f4b5f63'
 $source=if([IO.File]::Exists($backup)){$backup}else{$bank}
 if((Get-FileHash -LiteralPath $source).Hash -ine $known){throw 'The original menu bank differs from the uploaded version. No change made.'}
 $current=(Get-FileHash -LiteralPath $bank).Hash
 if($current -ine $known -and (![IO.File]::Exists($state) -or $current -ine [IO.File]::ReadAllText($state))){throw 'Menu sounds were changed separately. No change made.'}
 Write-Host "Game folder  $game"
 Write-Host '1  Silence the two bridge loops'
 Write-Host '2  Silence bridge loops and random menu effects'
 Write-Host '3  Choose WAV for bridge3 at 35% (mute other bridge and random effects)'
 Write-Host '4  Choose WAV for bridge at 35% (alternate if option 3 is silent)'
 Write-Host '5  Restore original menu audio'
 $choice=Read-Host 'Choose 1 to 5 or press Enter to cancel'
 if($choice -notin @('1','2','3','4','5')){exit 0}
 $original=[IO.File]::ReadAllBytes($source)
 $result=$original
 if($choice -ne '5'){
  Add-Type -Path (Join-Path $PSScriptRoot 'MenuBank.cs')
  $wav=$null
  $target=-1
  if($choice -in @('3','4')){
   $pick=New-Object System.Windows.Forms.OpenFileDialog
   $pick.Filter='16-bit PCM WAV|*.wav'
   if($pick.ShowDialog() -ne 'OK'){exit 0}
   if((Get-Item -LiteralPath $pick.FileName).Length -gt 256MB){throw 'Please use a WAV under 256 MB.'}
   $wav=[IO.File]::ReadAllBytes($pick.FileName)
   $target=if($choice -eq '3'){1}else{0}
  }
  $result=[MenuBank]::Build($original,$wav,$target,($choice -ne '1'))
 }
 Assert-GameClosed
 if(![IO.File]::Exists($backup)){[IO.File]::Copy($bank,$backup,$false)}
 $tmp=$bank+'.'+[guid]::NewGuid().ToString('N')
 try {
  [IO.File]::WriteAllBytes($tmp,$result)
  $hash=(Get-FileHash -LiteralPath $tmp).Hash
  $previous=$tmp+'.previous'
  [IO.File]::Replace($tmp,$bank,$previous)
  try {[IO.File]::WriteAllText($state,$hash)} catch {[IO.File]::Copy($previous,$bank,$true);throw}
  [IO.File]::Delete($previous)
 } finally {if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
 Write-Host 'Menu bank updated. Start the game to hear the result.'
 [void](Read-Host 'Press Enter to close')
} catch {Write-Host $_.Exception.Message -ForegroundColor Red;exit 1}
