param(
  [Parameter(Mandatory)][ValidateSet('text','hml','hwpx','hwp','png','fill')][string]$Action,
  [Parameter(Mandatory)][string]$In,
  [string]$Out,
  [string]$Map
)
# Hangul COM wrapper. All open/save happens in an ASCII temp dir: Hangul SaveAs hangs on Korean paths.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$In = (Resolve-Path -LiteralPath $In).Path
$ext = [IO.Path]::GetExtension($In).ToLower()
$fmtIn = @{ '.hwp'='HWP'; '.hwpx'='HWPX'; '.hml'='HWPML2X' }[$ext]
if (-not $fmtIn) { throw "unsupported input: $ext" }
$extOut = @{ text='.txt'; hml='.hml'; hwpx='.hwpx'; hwp='.hwp'; png='_pages'; fill='_filled.hwp' }[$Action]
if (-not $Out) { $Out = [IO.Path]::Combine([IO.Path]::GetDirectoryName($In), [IO.Path]::GetFileNameWithoutExtension($In) + $extOut) }
if ($Action -ne 'png' -and (Test-Path -LiteralPath $Out)) { throw "output exists (make a new version name): $Out" }

$tmp = Join-Path (Join-Path $env:PUBLIC 'hwptmp')([guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Force $tmp | Out-Null
$src = Join-Path $tmp "in$ext"
Copy-Item -LiteralPath $In $src

# Never close the user's own Hangul window: only Quit if COM started a new process.
$before = @(Get-Process Hwp -ErrorAction SilentlyContinue | ForEach-Object Id)
$h = New-Object -ComObject HWPFrame.HwpObject
$ownProc = @(Get-Process Hwp -ErrorAction SilentlyContinue | Where-Object { $before -notcontains $_.Id }).Count -gt 0
$h.XHwpWindows.Item(0).Visible = $true  # hidden window makes SaveAs hang
$null = $h.SetMessageBoxMode(0x2FFF1)
"security module: " + $h.RegisterModule('FilePathCheckDLL', 'FilePathCheckerModuleExample')
try {
  if (-not $h.Open($src, $fmtIn, 'forceopen:true')) { throw 'Hangul could not open the file' }
  "pages: $($h.PageCount)"
  switch ($Action) {
    'text' {
      [IO.File]::WriteAllText($Out, $h.GetTextFile('UNICODE', ''), [Text.Encoding]::UTF8)
    }
    'png' {
      New-Item -ItemType Directory -Force $Out | Out-Null
      for ($i = 0; $i -lt $h.PageCount; $i++) {
        $bp = Join-Path $tmp "p$($i+1).bmp"
        $null = $h.CreatePageImage($bp, $i, 100, 24, 'bmp')
        $b = [Drawing.Image]::FromFile($bp)
        $b.Save((Join-Path $Out ('p{0:D2}.png' -f ($i+1))), [Drawing.Imaging.ImageFormat]::Png); $b.Dispose()
      }
    }
    default {
      if ($Action -eq 'fill') {
        if (-not $Map) { throw 'fill needs -Map json' }
        $m = Get-Content -LiteralPath $Map -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($p in @($m.text.PSObject.Properties)) {
          $ps = $h.HParameterSet.HFindReplace
          $null = $h.HAction.GetDefault('AllReplace', $ps.HSet)
          $ps.FindString = $p.Name; $ps.ReplaceString = [string]$p.Value; $ps.IgnoreMessage = 1; $ps.Direction = 2; $ps.ReplaceMode = 1
          "text $($p.Name): " + $h.HAction.Execute('AllReplace', $ps.HSet)
        }
        foreach ($p in @($m.images.PSObject.Properties)) {
          $img = Join-Path $tmp ("img_" + [guid]::NewGuid().ToString('N').Substring(0,6) + [IO.Path]::GetExtension($p.Value.path))
          Copy-Item -LiteralPath $p.Value.path $img
          $bmp = [Drawing.Image]::FromFile($img); $ratio = $bmp.Height / $bmp.Width; $bmp.Dispose()
          $w = if ($p.Value.width) { [double]$p.Value.width } else { 100 }
          $null = $h.MovePos(2, 0, 0)
          $ps = $h.HParameterSet.HFindReplace
          $null = $h.HAction.GetDefault('RepeatFind', $ps.HSet)
          $ps.FindString = $p.Name; $ps.IgnoreMessage = 1; $ps.Direction = 0
          if ($h.HAction.Execute('RepeatFind', $ps.HSet)) {
            $null = $h.HAction.Run('Delete')
            $null = $h.InsertPicture($img, $true, 1, $false, $false, 0, $w, [math]::Round($w * $ratio, 1))
            "image $($p.Name): inserted"
          } else { "image $($p.Name): NOT FOUND" }
        }
        "pages after fill: $($h.PageCount)"
      }
      $fmtOut = @{ hml='HWPML2X'; hwpx='HWPX'; hwp='HWP'; fill='HWP' }[$Action]
      $dst = Join-Path $tmp ('out' + [IO.Path]::GetExtension($Out))
      if (-not $h.SaveAs($dst, $fmtOut, '')) { throw 'SaveAs failed' }
      Copy-Item -LiteralPath $dst -Destination $Out
    }
  }
  "saved: $Out"
} finally {
  $h.Clear(1)
  if ($ownProc) { $h.Quit() }
  Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
