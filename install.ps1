# Sims Narrator: install, or reinstall and mend, from GitHub, on the PC that plays.
# She pastes this one line into PowerShell (Start menu > type PowerShell > Enter; paste with a right click):
#
#   [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; irm https://raw.githubusercontent.com/Sheeseburger/sims-narrator-builds/main/install.ps1 | iex
#
# "irm | iex" runs this text without saving it as a file, so Windows' default "scripts are disabled"
# setting does not stop it, and nothing is left behind to run by mistake later.
#
# What this script does. It holds no secret; it pins his public key ($HisKey below).
#   1. Finds a Node.js it can trust: the one in a Sims Narrator copy already on this PC, or on the PATH,
#      or node.exe from the release "install". It takes the first that passes Windows' own Authenticode
#      check (signed by the OpenJS Foundation) and is version 20 or newer, and runs a copy of it from
#      %TEMP%\SimsNarrator-install (never from inside her copy, which is about to be replaced).
#   2. Downloads install.mjs and install.mjs.sig from that release and checks, with that Node.js, his
#      ed25519 signature on it by the key below. Anything else is refused before it runs.
#   3. Runs install.mjs, which asks for the folder and the password and does the rest: it checks his
#      signature on the manifest and every file's sha256 before it writes anything into her folder.
# Windows PowerShell 5.1 has no AES-GCM and no ed25519, so those checks run in Node.js.
#
# This file is plain ASCII on purpose, so that "irm | iex" and "powershell -File" read it the same.
# The words she reads are \u escapes: Ukrainian, or Russian when Windows itself speaks Russian.
#
# Tests only (launcher\test\installer-e2e.mjs in the project): the SNL_INSTALL_* settings below, from the
# environment or as parameters. -From must then be a stand-in on http://127.0.0.1:<port>, and only then
# may -Key name another key.
param(
  [string] $Repo = 'Sheeseburger/sims-narrator-builds',
  [string] $Tag = 'install',
  [string] $Folder = $env:SNL_INSTALL_FOLDER,
  [string] $From = $env:SNL_INSTALL_FROM,
  [string] $Key = $env:SNL_INSTALL_KEY,
  [string] $Desktop = $env:SNL_INSTALL_DESKTOP,
  [string] $Candidates = $env:SNL_INSTALL_CANDIDATES,
  [string] $LauncherPort = $env:SNL_INSTALL_PORT,
  [string] $VcRedist = $env:SNL_INSTALL_VC,
  [string] $VcRedistUrl = $env:SNL_INSTALL_VC_URL,
  [string] $Game = $env:SNL_INSTALL_GAME,
  [string] $Lang = $env:SNL_INSTALL_LANG,
  [switch] $FreshNode = [bool]$env:SNL_INSTALL_FRESH_NODE
)

& {
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'
  # His signing key (launcher\data\update\keys.json on his PC; fingerprint in his Two PCs sheet).
  $HisKey = 'ed25519:FApZhbQYWq4F+UCpK6usd2gAHiHapNVtGm/BzK+MuwI='
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

  $ru = $(if ($Lang) { $Lang -eq 'ru' } else { (Get-UICulture).TwoLetterISOLanguageName -eq 'ru' })
  # Each: Ukrainian, Russian.
  $Words = @{
    # Sims Narrator: getting the install ready...
    start = @('Sims Narrator: \u0433\u043e\u0442\u0443\u044e \u0432\u0441\u0442\u0430\u043d\u043e\u0432\u043b\u0435\u043d\u043d\u044f...',
      'Sims Narrator: \u0433\u043e\u0442\u043e\u0432\u043b\u044e \u0443\u0441\u0442\u0430\u043d\u043e\u0432\u043a\u0443...')
    # Downloading Node.js (about 90 MB)...
    node = @('\u0417\u0430\u0432\u0430\u043d\u0442\u0430\u0436\u0443\u044e Node.js (\u0431\u043b\u0438\u0437\u044c\u043a\u043e 90 \u041c\u0411)...',
      '\u0421\u043a\u0430\u0447\u0438\u0432\u0430\u044e Node.js (\u043e\u043a\u043e\u043b\u043e 90 \u041c\u0411)...')
    # Node.js did not pass Windows' signature check. Nothing was installed.
    nodeBad = @('Node.js \u043d\u0435 \u043f\u0440\u043e\u0439\u0448\u043e\u0432 \u043f\u0435\u0440\u0435\u0432\u0456\u0440\u043a\u0443 \u043f\u0456\u0434\u043f\u0438\u0441\u0443 Windows. \u041d\u0456\u0447\u043e\u0433\u043e \u043d\u0435 \u0432\u0441\u0442\u0430\u043d\u043e\u0432\u043b\u0435\u043d\u043e.',
      'Node.js \u043d\u0435 \u043f\u0440\u043e\u0448\u0451\u043b \u043f\u0440\u043e\u0432\u0435\u0440\u043a\u0443 \u043f\u043e\u0434\u043f\u0438\u0441\u0438 Windows. \u041d\u0438\u0447\u0435\u0433\u043e \u043d\u0435 \u0443\u0441\u0442\u0430\u043d\u043e\u0432\u043b\u0435\u043d\u043e.')
    # The installer did not pass the check of his signature. Nothing was installed. Tell him.
    helperBad = @('\u041f\u0440\u043e\u0433\u0440\u0430\u043c\u0430 \u0432\u0441\u0442\u0430\u043d\u043e\u0432\u043b\u0435\u043d\u043d\u044f \u043d\u0435 \u043f\u0440\u043e\u0439\u0448\u043b\u0430 \u043f\u0435\u0440\u0435\u0432\u0456\u0440\u043a\u0443 \u0439\u043e\u0433\u043e \u043f\u0456\u0434\u043f\u0438\u0441\u0443. \u041d\u0456\u0447\u043e\u0433\u043e \u043d\u0435 \u0432\u0441\u0442\u0430\u043d\u043e\u0432\u043b\u0435\u043d\u043e. \u0421\u043a\u0430\u0436\u0438 \u0439\u043e\u043c\u0443.',
      '\u041f\u0440\u043e\u0433\u0440\u0430\u043c\u043c\u0430 \u0443\u0441\u0442\u0430\u043d\u043e\u0432\u043a\u0438 \u043d\u0435 \u043f\u0440\u043e\u0448\u043b\u0430 \u043f\u0440\u043e\u0432\u0435\u0440\u043a\u0443 \u0435\u0433\u043e \u043f\u043e\u0434\u043f\u0438\u0441\u0438. \u041d\u0438\u0447\u0435\u0433\u043e \u043d\u0435 \u0443\u0441\u0442\u0430\u043d\u043e\u0432\u043b\u0435\u043d\u043e. \u0421\u043a\u0430\u0436\u0438 \u0435\u043c\u0443.')
    # Could not download: {0}. Check the internet and try again.
    net = @('\u041d\u0435 \u0432\u0434\u0430\u043b\u043e\u0441\u044f \u0437\u0430\u0432\u0430\u043d\u0442\u0430\u0436\u0438\u0442\u0438: {0}. \u041f\u0435\u0440\u0435\u0432\u0456\u0440 \u0456\u043d\u0442\u0435\u0440\u043d\u0435\u0442 \u0456 \u0441\u043f\u0440\u043e\u0431\u0443\u0439 \u0449\u0435 \u0440\u0430\u0437.',
      '\u041d\u0435 \u0443\u0434\u0430\u043b\u043e\u0441\u044c \u0441\u043a\u0430\u0447\u0430\u0442\u044c: {0}. \u041f\u0440\u043e\u0432\u0435\u0440\u044c \u0438\u043d\u0442\u0435\u0440\u043d\u0435\u0442 \u0438 \u043f\u043e\u043f\u0440\u043e\u0431\u0443\u0439 \u0435\u0449\u0451 \u0440\u0430\u0437.')
    # It did not work: {0}
    failed = @('\u041d\u0435 \u0432\u0438\u0439\u0448\u043b\u043e: {0}',
      '\u041d\u0435 \u043f\u043e\u043b\u0443\u0447\u0438\u043b\u043e\u0441\u044c: {0}')
    # This line can simply be run again.
    again = @('\u0426\u0435\u0439 \u0440\u044f\u0434\u043e\u043a \u043c\u043e\u0436\u043d\u0430 \u043f\u0440\u043e\u0441\u0442\u043e \u0437\u0430\u043f\u0443\u0441\u0442\u0438\u0442\u0438 \u0449\u0435 \u0440\u0430\u0437.',
      '\u042d\u0442\u0443 \u0441\u0442\u0440\u043e\u043a\u0443 \u043c\u043e\u0436\u043d\u043e \u043f\u0440\u043e\u0441\u0442\u043e \u0437\u0430\u043f\u0443\u0441\u0442\u0438\u0442\u044c \u0435\u0449\u0451 \u0440\u0430\u0437.')
  }
  function Say([string] $name, [string] $arg = '') {
    $text = [regex]::Unescape($Words[$name][[int][bool]$ru])
    Write-Host $text.Replace('{0}', $arg)
  }

  # Checks his signature on install.mjs, or says whether this Node.js is new enough ("version").
  $VerifyJs = @'
const fs = require('fs');
const crypto = require('crypto');
const [what, key, file, sigFile] = process.argv.slice(2);
if (what === 'version') process.exit(Number(process.versions.node.split('.')[0]) >= 20 ? 0 : 4);
try {
  const raw = Buffer.from(String(key).replace(/^ed25519:/, ''), 'base64');
  if (raw.length !== 32) process.exit(3);
  const pub = crypto.createPublicKey({ key: Buffer.concat([Buffer.from('302a300506032b6570032100', 'hex'), raw]), format: 'der', type: 'spki' });
  const sig = Buffer.from(fs.readFileSync(sigFile, 'utf8').trim(), 'base64');
  const signed = Buffer.concat([Buffer.from('snl-install-helper/1\n', 'utf8'), fs.readFileSync(file)]);
  process.exit(sig.length === 64 && crypto.verify(null, signed, pub, sig) ? 0 : 3);
} catch (error) {
  process.exit(3);
}
'@

  # A download with its progress shown, at most $max bytes, kept only when whole.
  function Get-File([string] $url, [string] $out, [long] $max) {
    $part = "$out.part"
    $request = [Net.WebRequest]::Create($url)
    $request.UserAgent = 'sims-narrator-installer'
    $request.Timeout = 60000
    $request.ReadWriteTimeout = 120000
    $response = $request.GetResponse()
    try {
      $total = $response.ContentLength
      if ($total -gt $max) { throw "$url is larger than it can be" }
      $stream = $response.GetResponseStream()
      $file = [IO.File]::Create($part)
      try {
        $buffer = New-Object byte[] (1MB)
        $done = 0
        $shown = [DateTime]::MinValue
        while (($n = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
          $file.Write($buffer, 0, $n)
          $done += $n
          if ($done -gt $max) { throw "$url is larger than it can be" }
          if ($total -gt 1MB -and ([DateTime]::Now - $shown).TotalMilliseconds -ge 500) {
            Write-Host -NoNewline ("`r  {0,3}%  {1:N0} / {2:N0} MB  " -f [int](100 * $done / $total), ($done / 1MB), ($total / 1MB))
            $shown = [DateTime]::Now
          }
        }
        if ($total -gt 1MB) { Write-Host '' }
      } finally {
        $file.Close()
        $stream.Close()
      }
    } finally {
      $response.Close()
    }
    Move-Item -LiteralPath $part -Destination $out -Force
  }

  # Windows' own check: a valid Authenticode signature of the OpenJS Foundation (the makers of Node.js).
  function Test-Node([string] $exe) {
    try {
      $sig = Get-AuthenticodeSignature -LiteralPath $exe
      return ($sig.Status -eq 'Valid' -and [string]$sig.SignerCertificate.Subject -match '(^|, )O=OpenJS Foundation(,|$)')
    } catch {
      return $false
    }
  }

  try {
    if ($From) {
      if ($From -notmatch '^http://127\.0\.0\.1:\d{1,5}$') { throw 'A test source (-From) must be http://127.0.0.1:<port>.' }
      if (-not $Key) { $Key = $HisKey }
    } else {
      $Key = $HisKey
    }
    Say 'start'
    $Releases = $(if ($From) { "$From/$Repo/releases/download/$Tag" } else { "https://github.com/$Repo/releases/download/$Tag" })
    $Work = Join-Path $env:TEMP 'SimsNarrator-install'
    New-Item -ItemType Directory -Force -Path $Work | Out-Null

    # Copies already on this PC: the desktop shortcut's, a running launcher's, the usual folders.
    $found = New-Object System.Collections.Generic.List[string]
    $desk = $(if ($Desktop) { $Desktop } else { [Environment]::GetFolderPath('Desktop') })
    $lnk = Join-Path $desk 'Sims Narrator.lnk'
    if (Test-Path -LiteralPath $lnk) {
      try {
        $target = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk).TargetPath
        if ($target -match '^(.*)\\launcher\\[^\\]+$') { $found.Add($Matches[1]) }
      } catch { }
    }
    if (-not $From) {
      try {
        Get-CimInstance Win32_Process -Filter "Name = 'node.exe'" | ForEach-Object {
          if ([string]$_.ExecutablePath -match '^(.*)\\launcher\\node\\node\.exe$' -and [string]$_.CommandLine -match 'server\.mjs') { $found.Add($Matches[1]) }
        }
      } catch { }
    }
    $cands = $(if ($Candidates) { @($Candidates.Split(';') | Where-Object { $_ }) } elseif ($From) { @() } else { @('C:\SimsNarrator', 'D:\SimsNarrator') })
    foreach ($dir in $cands) { if (Test-Path -LiteralPath (Join-Path $dir 'launcher\server.mjs')) { $found.Add($dir) } }

    # A Node.js to run the installer with.
    $verify = Join-Path $Work 'verify.cjs'
    [IO.File]::WriteAllText($verify, $VerifyJs, (New-Object Text.UTF8Encoding($false)))
    $node = Join-Path $Work 'node.exe'
    $nodeOk = $false
    $tries = @()
    if (-not $FreshNode) {
      if (Test-Path -LiteralPath $node) { $tries += $node }
      foreach ($dir in $found) { $tries += (Join-Path $dir 'launcher\node\node.exe') }
      $onPath = Get-Command node.exe -ErrorAction SilentlyContinue
      if ($onPath) { $tries += $onPath.Source }
    }
    foreach ($exe in $tries) {
      if (-not (Test-Path -LiteralPath $exe)) { continue }
      try {
        if ($exe -ne $node) { Copy-Item -LiteralPath $exe -Destination $node -Force }
        if (Test-Node $node) {
          & $node $verify version
          if ($LASTEXITCODE -eq 0) { $nodeOk = $true; break }
        }
      } catch { }
    }
    if (-not $nodeOk) {
      Remove-Item -LiteralPath $node -Force -ErrorAction SilentlyContinue
      Say 'node'
      try { Get-File "$Releases/node.exe" $node 300MB } catch { Say 'net' $_.Exception.Message; Say 'again'; Write-Host '[result: network]'; return }
      if (-not (Test-Node $node)) {
        Remove-Item -LiteralPath $node -Force -ErrorAction SilentlyContinue
        Say 'nodeBad'
        Write-Host '[result: node-not-signed]'
        return
      }
      & $node $verify version
      if ($LASTEXITCODE -ne 0) { Say 'nodeBad'; Write-Host '[result: node-too-old]'; return }
    }

    # The installer itself, and his signature on it.
    $helper = Join-Path $Work 'install.mjs'
    $helperSig = Join-Path $Work 'install.mjs.sig'
    Remove-Item -LiteralPath $helper, $helperSig -Force -ErrorAction SilentlyContinue
    try {
      Get-File "$Releases/install.mjs" $helper 4MB
      Get-File "$Releases/install.mjs.sig" $helperSig 4KB
    } catch {
      Say 'net' $_.Exception.Message
      Say 'again'
      Write-Host '[result: network]'
      return
    }
    & $node $verify helper $Key $helper $helperSig
    if ($LASTEXITCODE -ne 0) {
      Remove-Item -LiteralPath $helper, $helperSig -Force -ErrorAction SilentlyContinue
      Say 'helperBad'
      Write-Host '[result: helper-not-signed]'
      return
    }

    $opts = @{ repo = $Repo; tag = $Tag; key = $Key; from = $From; folder = $Folder; found = @($found); desktop = $desk; bootDir = $Work
      lang = $(if ($ru) { 'ru' } else { 'uk' }) }
    if ($Candidates -or $From) { $opts.candidates = @($cands) }
    if ($LauncherPort) { $opts.port = [int]$LauncherPort }
    if ($VcRedist) { $opts.vc = $VcRedist }
    if ($VcRedistUrl) { $opts.vcUrl = $VcRedistUrl }
    if ($Game) { $opts.game = @($Game.Split(';') | Where-Object { $_ }) }
    $env:SNL_INSTALL_OPTS = ($opts | ConvertTo-Json -Compress -Depth 4)
    try {
      & $node $helper
      $code = $LASTEXITCODE
    } finally {
      Remove-Item Env:SNL_INSTALL_OPTS -ErrorAction SilentlyContinue
    }
    if ($code -eq 0) {
      Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue
    } else {
      Say 'again'
    }
  } catch {
    Say 'failed' $_.Exception.Message
    Say 'again'
    Write-Host '[result: error]'
  }
}
