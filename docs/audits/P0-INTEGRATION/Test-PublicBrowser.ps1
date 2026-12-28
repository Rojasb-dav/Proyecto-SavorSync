[CmdletBinding()]
param([string]$Build = 'mobile/build/web', [uri]$PreviewUrl)

if ($PreviewUrl -and ($PreviewUrl.Scheme -ne 'https' -or $PreviewUrl.Host -notlike '*.vercel.app' -or
    $PreviewUrl.UserInfo -or $PreviewUrl.Query -or $PreviewUrl.Fragment -or
    $PreviewUrl.AbsolutePath -ne '/' -or -not $PreviewUrl.IsDefaultPort)) {
    throw 'Use the HTTPS root of the Preview, without credentials or URL parameters.'
}

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing

function Get-LoopbackPort {
    $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    $listener.Start()
    try { $listener.LocalEndpoint.Port } finally { $listener.Stop() }
}

function Send-Cdp([string]$method, [hashtable]$params = @{}) {
    $script:sequence++
    $id = $script:sequence
    $message = @{ id=$id; method=$method; params=$params } | ConvertTo-Json -Compress -Depth 10
    $outbound = [ArraySegment[byte]]::new([Text.Encoding]::UTF8.GetBytes($message))
    $stop = [Threading.CancellationTokenSource]::new([TimeSpan]::FromSeconds(25))
    try {
        $null = $socket.SendAsync($outbound, [Net.WebSockets.WebSocketMessageType]::Text, $true,
            $stop.Token).GetAwaiter().GetResult()
        do {
            $stream = [IO.MemoryStream]::new()
            try {
                do {
                    $received = $socket.ReceiveAsync([ArraySegment[byte]]::new($buffer), $stop.Token).GetAwaiter().GetResult()
                    if ($received.MessageType -eq [Net.WebSockets.WebSocketMessageType]::Close) { throw 'Chrome closed CDP.' }
                    $stream.Write($buffer,0,$received.Count)
                } until ($received.EndOfMessage)
                $entry = [Text.Encoding]::UTF8.GetString($stream.ToArray()) | ConvertFrom-Json
            } finally { $stream.Dispose() }
            if ($entry.PSObject.Properties['id'] -and $entry.id -eq $id) {
                if ($entry.PSObject.Properties['error']) { throw "CDP command failed: $method" }
                return $entry.result
            }
            if ($entry.PSObject.Properties['method']) {
                if ($entry.method -eq 'Runtime.exceptionThrown') { $script:exceptions++ }
                if ($entry.method -eq 'Log.entryAdded' -and $entry.params.entry.level -eq 'error') {
                    $script:consoleErrors++
                }
                if ($entry.method -eq 'Network.responseReceived' -and $entry.params.response.status -ge 400) {
                    $script:httpErrors++
                }
            }
        } while ($true)
    } finally { $stop.Dispose() }
}

function Test-Page([string]$name,[string]$url,[int]$expectedProxy) {
    $script:exceptions = $script:consoleErrors = $script:httpErrors = 0
    $null = Send-Cdp Page.navigate @{ url=$url }
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $state = $null
    do {
        Start-Sleep -Milliseconds 350
        $observed = Send-Cdp Runtime.evaluate @{
            expression = '({state:document.readyState, origin:location.origin, firstFrame:!!window.__p0FirstFrame, view:!!document.querySelector("flutter-view")})'
            returnByValue = $true
        }
        if ($observed.result.PSObject.Properties['value']) { $state = $observed.result.value }
    } until (($state -and $state.firstFrame) -or $clock.Elapsed.TotalSeconds -ge 55)
    if (-not $state) { throw 'No browser state.' }
    $firstFrameMs = $clock.ElapsedMilliseconds
    $capture = Send-Cdp Page.captureScreenshot @{format='png'}
    $stream = [IO.MemoryStream]::new([Convert]::FromBase64String($capture.data))
    $bitmap = $null
    try {
        $bitmap = [Drawing.Bitmap]::new($stream)
        $sampleColors = [Collections.Generic.HashSet[int]]::new()
        for ($x=10; $x -lt $bitmap.Width; $x+=11) {
            for ($y=10; $y -lt $bitmap.Height; $y+=11) {
                $null = $sampleColors.Add($bitmap.GetPixel($x,$y).ToArgb())
            }
        }
        $colors = $sampleColors.Count
    } finally { if ($bitmap) { $bitmap.Dispose() }; $stream.Dispose() }
    $pageExceptions = $script:exceptions
    $pageConsoleErrors = $script:consoleErrors
    $pageHttpErrors = $script:httpErrors
    $apiTest = Send-Cdp Runtime.evaluate @{
        expression = "fetch('https://proyecto-savorsync.onrender.com/api/v1/restaurants').then(r => ({status:r.status})).catch(() => ({status:0}))"
        awaitPromise = $true
        returnByValue = $true
    }
    $status = $apiTest.result.value.status
    "BROWSER name=$name ready=$($state.state) firstFrame=$($state.firstFrame) flutterView=$($state.view) frameMs=$firstFrameMs colors=$colors exceptions=$pageExceptions consoleErrors=$pageConsoleErrors httpErrors=$pageHttpErrors corsProbe=$status expectedCors=$expectedProxy"
    if (-not ($state.firstFrame -and $state.view -and $state.state -eq 'complete') -or $colors -lt 2 -or
        $pageExceptions -gt 0 -or $pageConsoleErrors -gt 0 -or $pageHttpErrors -gt 0 -or $status -ne $expectedProxy) {
        throw "Browser smoke did not match expectations: $name"
    }
}

$profile = Join-Path ([IO.Path]::GetTempPath()) ('savorsync-p0-browser-' + [Guid]::NewGuid().ToString('N'))
$localPort = Get-LoopbackPort
$debugPort = Get-LoopbackPort
$absoluteBuild = (Resolve-Path -LiteralPath $Build).Path
$chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
$staticSource = @'
const http = require('http');
const fs = require('fs');
const path = require('path');
const { root, port } = JSON.parse(process.env.P0_SMOKE_STATIC);
const mime = { '.html':'text/html', '.js':'application/javascript', '.json':'application/json',
  '.wasm':'application/wasm', '.png':'image/png', '.ico':'image/x-icon', '.svg':'image/svg+xml' };
http.createServer((req,res) => {
  try {
    const pathname = decodeURIComponent(new URL(req.url,'http://localhost').pathname);
    const file = path.resolve(root, '.' + (pathname === '/' ? '/index.html' : pathname));
    if (!file.startsWith(root + path.sep) || !fs.statSync(file).isFile()) throw new Error();
    res.setHeader('Content-Type',mime[path.extname(file)] || 'application/octet-stream');
    fs.createReadStream(file).pipe(res);
  } catch { res.writeHead(404).end(); }
}).listen(port,'127.0.0.1');
'@
$server = $null
$browser = $null
$socket = $null
$buffer = New-Object byte[] 65536
$script:sequence = 0
try {
    $server = Start-Job -ArgumentList $staticSource,$absoluteBuild,$localPort -ScriptBlock {
        param($source,$root,$port)
        $env:P0_SMOKE_STATIC = @{root=$root;port=$port} | ConvertTo-Json -Compress
        $source | node -
    }
    $browserArgs = @('--headless=new','--no-first-run','--no-default-browser-check','--window-size=1100,850',
        "--remote-debugging-port=$debugPort",'--remote-debugging-address=127.0.0.1',
        ('--user-data-dir="' + $profile + '"'),'about:blank')
    $browser = Start-Process -FilePath $chrome -ArgumentList $browserArgs -PassThru
    $devtools = $null
    for ($i=0; $i -lt 30 -and -not $devtools; $i++) {
        try {
            $targets = Invoke-RestMethod -Uri "http://127.0.0.1:$debugPort/json/list" -TimeoutSec 2
            $devtools = $targets | Where-Object { $_.type -eq 'page' } | Select-Object -First 1
        } catch { Start-Sleep -Milliseconds 300 }
    }
    if (-not $devtools) { throw 'DevTools unavailable.' }
    $socket = [Net.WebSockets.ClientWebSocket]::new()
    $null = $socket.ConnectAsync([uri]$devtools.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
    foreach ($domain in @('Page','Network','Runtime','Log')) { $null = Send-Cdp "$domain.enable" }
    $null = Send-Cdp Page.addScriptToEvaluateOnNewDocument @{
        source = "window.addEventListener('flutter-first-frame', () => { window.__p0FirstFrame = true; });"
    }
    Test-Page 'local-release' "http://127.0.0.1:$localPort/" 0
    if ($PreviewUrl) { Test-Page 'vercel-preview' $PreviewUrl.AbsoluteUri 200 }
    else { Test-Page 'vercel-public' 'https://proyecto-savorsync-mobile.vercel.app/' 200 }
} finally {
    if ($socket) { $socket.Dispose() }
    if ($browser -and -not $browser.HasExited) { Stop-Process -Id $browser.Id -ErrorAction SilentlyContinue }
    if ($server) { Stop-Job $server -ErrorAction SilentlyContinue; Remove-Job $server -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $profile) { Remove-Item -LiteralPath $profile -Recurse -Force -ErrorAction SilentlyContinue }
}
