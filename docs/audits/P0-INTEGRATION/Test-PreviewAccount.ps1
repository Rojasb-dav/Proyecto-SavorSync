[CmdletBinding()]
param([string]$EvidenceFile)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Net.Http
$handler = [Net.Http.HttpClientHandler]::new()
$handler.AllowAutoRedirect = $false
$client = [Net.Http.HttpClient]::new($handler)
$client.Timeout = [TimeSpan]::FromSeconds(35)
$api = 'https://proyecto-savorsync.onrender.com/api/v1'
$stage = 'Consent'
$password = $null
$token = $null
$exitCode = 1

function Write-Result([string]$line) {
    Write-Host $line
    if ($EvidenceFile) { [IO.File]::AppendAllText($EvidenceFile, $line + [Environment]::NewLine) }
}

function Invoke-Check([string]$name,[string]$method,[string]$path,[hashtable]$payload,[string]$bearer,[bool]$readJson) {
    $request = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($method),"$api$path")
    $response = $null
    $timer = [Diagnostics.Stopwatch]::StartNew()
    try {
        $request.Headers.Add('X-Platform','web')
        if ($bearer) { $request.Headers.Authorization = [Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer',$bearer) }
        if ($null -ne $payload) {
            $request.Content = [Net.Http.StringContent]::new(($payload | ConvertTo-Json -Compress),
                [Text.Encoding]::UTF8,'application/json')
        }
        $completion = if ($readJson) { [Net.Http.HttpCompletionOption]::ResponseContentRead }
            else { [Net.Http.HttpCompletionOption]::ResponseHeadersRead }
        $response = $client.SendAsync($request,$completion).GetAwaiter().GetResult()
        $status = [int]$response.StatusCode
        $cache = $response.Headers.CacheControl
        $values = $null
        $nosniff = $response.Headers.TryGetValues('X-Content-Type-Options',[ref]$values) -and @($values) -contains 'nosniff'
        $noStore = $null -ne $cache -and $cache.NoStore
        Write-Result "$name HTTP=$status ms=$($timer.ElapsedMilliseconds) noStore=$noStore nosniff=$nosniff"
        $data = $null
        if ($readJson -and $status -eq 200) {
            $data = ConvertFrom-Json -InputObject ($response.Content.ReadAsStringAsync().GetAwaiter().GetResult())
        }
        [pscustomobject]@{ Status=$status; Data=$data; NoStore=$noStore; NoSniff=$nosniff }
    } finally { if ($response) { $response.Dispose() }; $request.Dispose() }
}

try {
    Write-Host 'Usa solo una cuenta Foodie de pruebas ya existente y verificada. La prueba crea y cierra su propia sesion.'
    if ((Read-Host 'Escribe PRUEBA para continuar') -cne 'PRUEBA') { throw 'Cancelled.' }
    $stage = 'Login'
    $email = Read-Host 'Correo de la cuenta de pruebas'
    $password = Read-Host 'Clave de la cuenta de pruebas' -AsSecureString
    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($password)
    try {
        $login = Invoke-Check 'TEST_LOGIN' POST '/auth/login' @{
            email=$email; password=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer)
        } '' $true
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer)
        $password.Dispose()
        $password = $null
    }
    if ($login.Status -ne 200 -or -not $login.Data.token) { throw 'Login unavailable.' }
    $token = $login.Data.token
    if ($login.Data.user.role -ne 'foodie' -or -not $login.Data.user.emailVerified) { throw 'Wrong fixture role.' }
    $stage = 'AuthorizedReads'
    $me = Invoke-Check 'TEST_SELF' GET '/auth/me' $null $token $true
    $reservations = Invoke-Check 'TEST_OWN_RESERVATIONS' GET '/reservations' $null $token $false
    if ($me.Status -ne 200 -or -not $me.NoStore -or -not $me.NoSniff -or $reservations.Status -ne 200) {
        throw 'Authorized read did not match.'
    }
    $stage = 'DeniedAdminRead'
    $admin = Invoke-Check 'TEST_ADMIN_DENIED' GET '/users' $null $token $false
    if ($admin.Status -ne 403 -or -not $admin.NoStore -or -not $admin.NoSniff) { throw 'Admin denial did not match.' }
    $stage = 'PublicProfilePrivacy'
    $ownId = [uri]::EscapeDataString([string]$me.Data.id)
    $profile = Invoke-Check 'TEST_PUBLIC_PROFILE' GET "/users/$ownId" $null '' $true
    if ($profile.Status -ne 200) { throw 'Public fixture profile unavailable.' }
    foreach ($field in @('email','phone','password','passwordHash','token')) {
        $property = $profile.Data.PSObject.Properties[$field]
        if ($property -and -not [string]::IsNullOrEmpty([string]$property.Value)) { throw 'Sensitive public field present.' }
    }
    Write-Result 'TEST_PUBLIC_PROFILE_PRIVACY=PASS'
    $stage = 'Logout'
    $closed = Invoke-Check 'TEST_LOGOUT' POST '/auth/logout' $null $token $false
    if ($closed.Status -ne 200) { throw 'Logout failed.' }
    $stage = 'Revocation'
    $revoked = Invoke-Check 'TEST_REVOKED' GET '/auth/me' $null $token $false
    if ($revoked.Status -ne 401 -or -not $revoked.NoStore -or -not $revoked.NoSniff) { throw 'Revocation did not match.' }
    $token = $null
    $exitCode = 0
} catch {
    Write-Result "PREVIEW_ACCOUNT_STOP=$stage"
} finally {
    if ($token) {
        try { $null = Invoke-Check 'TEST_CLEANUP_LOGOUT' POST '/auth/logout' $null $token $false }
        catch { Write-Result 'TEST_CLEANUP_LOGOUT=FAILED' }
    }
    if ($password) { $password.Dispose() }
    $client.Dispose()
    Remove-Variable -Name token,login,email,me,profile,ownId -ErrorAction SilentlyContinue
}
Write-Result "PREVIEW_ACCOUNT_EXIT=$exitCode"
exit $exitCode
