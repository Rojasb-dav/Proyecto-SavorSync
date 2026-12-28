[CmdletBinding()]
param([string]$EvidenceFile)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Net.Http
$handler = [Net.Http.HttpClientHandler]::new()
$handler.AllowAutoRedirect = $false
$http = [Net.Http.HttpClient]::new($handler)
$http.Timeout = [TimeSpan]::FromSeconds(90)
$baseUrl = 'https://proyecto-savorsync.onrender.com/api/v1'
$stage = 'Consent'
$exitCode = 1
$password = $null
$otp = $null
$sessions = [Collections.Generic.List[string]]::new()

function Status([string]$line) {
    Write-Host $line
    if ($EvidenceFile) { [IO.File]::AppendAllText($EvidenceFile, $line + [Environment]::NewLine) }
}

function Unseal([Security.SecureString]$secret) {
    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
    try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
}

function Request([string]$name,[string]$method,[string]$path,[int]$expected,[hashtable]$body,[string]$token,[bool]$json) {
    $request = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($method), ($baseUrl + $path))
    $response = $null
    $watch = [Diagnostics.Stopwatch]::StartNew()
    try {
        $request.Headers.Add('X-Platform','web')
        if ($token) { $request.Headers.Authorization = [Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer',$token) }
        if ($null -ne $body) {
            $request.Content = [Net.Http.StringContent]::new(($body | ConvertTo-Json -Compress),
                [Text.Encoding]::UTF8,'application/json')
        }
        $response = $http.SendAsync($request,[Net.Http.HttpCompletionOption]::ResponseHeadersRead).GetAwaiter().GetResult()
        $statusCode = [int]$response.StatusCode
        Status "$name HTTP=$statusCode expected=$expected ms=$($watch.ElapsedMilliseconds)"
        if ($statusCode -ne $expected) { throw 'Unexpected response.' }
        if ($json) { return ConvertFrom-Json -InputObject ($response.Content.ReadAsStringAsync().GetAwaiter().GetResult()) }
    } finally {
        if ($response) { $response.Dispose() }
        $request.Dispose()
    }
}

function Assert-Session($data) {
    if ($data.token) { $sessions.Add([string]$data.token) }
    if (-not $data.token -or $data.user.role -ne 'foodie' -or -not $data.user.emailVerified) {
        throw 'Unexpected test account session.'
    }
}

try {
    Write-Host 'El registro crea una unica cuenta Foodie sintetica en Render. Usa un buzon propio reservado para la prueba.'
    if ((Read-Host 'Teclea REGISTRAR para ejecutar el unico registro autorizado') -cne 'REGISTRAR') { throw 'Cancelled.' }
    $email = (Read-Host 'Correo del buzon de pruebas').Trim()
    $password = Read-Host 'Nueva clave de la cuenta sintetica (minimo 16 caracteres, maximo 72 bytes)' -AsSecureString
    $plain = Unseal $password
    if ($plain.Length -lt 16 -or [Text.Encoding]::UTF8.GetByteCount($plain) -gt 72) { throw 'Invalid synthetic password.' }
    $stage = 'Registration'
    $name = 'qa' + [Guid]::NewGuid().ToString('N').Substring(0,18)
    $registration = Request 'REGISTER' POST '/auth/register' 202 @{
        email=$email; username=$name; fullName='SavorSync QA V36D'; role='foodie'; password=$plain
    } '' $true
    $plain = $null
    if (-not $registration.challengeId -or -not $registration.verificationRequired -or
        $registration.PSObject.Properties['token']) { throw 'Unexpected registration contract.' }
    $stage = 'BeforeVerification'
    Request 'UNVERIFIED_LOGIN' POST '/auth/login' 403 @{email=$email;password=(Unseal $password)} '' $false
    $stage = 'Verification'
    $otp = Read-Host 'Codigo OTP recibido en el buzon de pruebas' -AsSecureString
    $verified = Request 'OTP_VERIFY' POST '/auth/email/verify' 200 @{
        challengeId=$registration.challengeId; code=(Unseal $otp)
    } '' $true
    $otp.Dispose()
    $otp = $null
    Assert-Session $verified
    $stage = 'Login'
    Request 'INVALID_LOGIN' POST '/auth/login' 401 @{
        email=$email; password=('InvalidSynthetic-' + [Guid]::NewGuid().ToString('N'))
    } '' $false
    $login = Request 'VALID_LOGIN' POST '/auth/login' 200 @{email=$email;password=(Unseal $password)} '' $true
    Assert-Session $login
    $stage = 'Authorization'
    $me = Request 'OWN_PROFILE' GET '/auth/me' 200 $null $login.token $true
    if ($me.id -ne $login.user.id -or $me.role -ne 'foodie') { throw 'Wrong profile returned.' }
    Request 'OWN_RESERVATIONS' GET '/reservations' 200 $null $login.token $false
    Request 'ADMIN_ROUTE' GET '/users' 403 $null $login.token $false
    $path = '/users/' + [uri]::EscapeDataString([string]$me.id)
    $profile = Request 'PUBLIC_FIXTURE' GET $path 200 $null '' $true
    foreach ($field in @('email','phone','password','passwordHash','token')) {
        $property = $profile.PSObject.Properties[$field]
        if ($property -and -not [string]::IsNullOrEmpty([string]$property.Value)) { throw 'Sensitive field returned.' }
    }
    Status 'FIXTURE_PRIVACY=PASS'
    $stage = 'Logout'
    Request 'LOGOUT' POST '/auth/logout' 200 $null $login.token $false
    Request 'REVOKED_TOKEN' GET '/auth/me' 401 $null $login.token $false
    $null = $sessions.Remove([string]$login.token)
    $exitCode = 0
} catch {
    Status "FIXTURE_STOP=$stage"
} finally {
    foreach ($session in $sessions) {
        try { Request 'CLEANUP_LOGOUT' POST '/auth/logout' 200 $null $session $false }
        catch { Status 'CLEANUP_LOGOUT_FAILED'; $exitCode = 1 }
    }
    $sessions.Clear()
    if ($otp) { $otp.Dispose() }
    if ($password) { $password.Dispose() }
    $http.Dispose()
    Remove-Variable -Name plain,email,registration,verified,login,session,me,profile -ErrorAction SilentlyContinue
}
Status "FIXTURE_EXIT=$exitCode"
exit $exitCode
