[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$image = 'savorsync-backend:v36c-local'
$expected = 'sha256:78ecd51601257d4bb9b958d0e0aa1808dff71a2a6472a4ef233a7148a8bdb4ee'
$tag = 'savorsync-p0-' + [Guid]::NewGuid().ToString('N').Substring(0,10)
$mysql = "$tag-db"
$app = "$tag-api"
$network = "$tag-net"
$dns = 'mysql.p0.fixture.test'
$schema = 'savorsync_v34_validation'
$folder = Join-Path ([IO.Path]::GetTempPath()) $tag
$nativeSecretNames = @('MYSQL_ROOT_PASSWORD','SPRING_DATASOURCE_PASSWORD','APP_JWT_SECRET')
$createdDb = $false
$createdApp = $false
$createdNetwork = $false
$stage = 'Preflight'

function Assert-Native([string]$failure) {
    if ($LASTEXITCODE -ne 0) { throw $failure }
}

function Invoke-DockerQuiet {
    $ErrorActionPreference = 'SilentlyContinue'
    docker @args *> $null
    return $LASTEXITCODE
}

function Invoke-FixtureSql([string]$sql) {
    $command = 'export MYSQL_PWD=$MYSQL_ROOT_PASSWORD; exec mysql -uroot --batch --skip-column-names'
    $sql | docker exec -i $mysql sh -c $command
    Assert-Native 'SQL on isolated fixture failed.'
}

function Get-Health([string]$uri) {
    $elapsed = [Diagnostics.Stopwatch]::StartNew()
    do {
        $code = curl.exe --silent --connect-timeout 2 --max-time 5 --output NUL --write-out '%{http_code}' $uri
        if ($code -eq '200') { return $elapsed.ElapsedMilliseconds }
        Start-Sleep -Milliseconds 500
    } until ($elapsed.Elapsed.TotalSeconds -ge 75)
    throw 'Health did not recover within the fixture observation window.'
}

try {
    $actual = docker image inspect --format '{{.Id}}' $image
    if ($LASTEXITCODE -ne 0 -or $actual -ne $expected) { throw 'Unexpected candidate image.' }
    $env:MYSQL_ROOT_PASSWORD = [Guid]::NewGuid().ToString('N')
    $env:SPRING_DATASOURCE_PASSWORD = [Guid]::NewGuid().ToString('N')
    $env:APP_JWT_SECRET = [Guid]::NewGuid().ToString('N') + [Guid]::NewGuid().ToString('N')
    $null = [IO.Directory]::CreateDirectory($folder)
    $certWrite = "type=bind,source=$folder,target=/fixture"
    $certRead = "$certWrite,readonly"
    $caMount = "type=bind,source=$folder\fixture.pem,target=/etc/secrets/aiven-ca.pem,readonly"
    $stage = 'CreateFixtureCertificate'
    $generate = 'openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=MySQL-P0-Fixture -addext subjectAltName=DNS:' + $dns + ' -keyout /fixture/fixture.key -out /fixture/fixture.pem && chmod 644 /fixture/fixture.key'
    if ((Invoke-DockerQuiet run --rm --pull never --log-driver none --network none --entrypoint sh --mount $certWrite $image -c $generate) -ne 0) {
        throw 'Fixture certificate generation failed.'
    }
    $stage = 'IsolatedNetworkAndDb'
    $null = docker network create $network
    Assert-Native 'Fixture network creation failed.'
    $createdNetwork = $true
    $null = docker run -d --pull never --name $mysql --network $network --network-alias $dns --memory 900m --tmpfs /var/lib/mysql:rw,size=550m --env MYSQL_ROOT_PASSWORD --mount $certRead mysql:8.4 '--character-set-server=utf8mb4' '--collation-server=utf8mb4_unicode_ci' '--ssl-ca=/fixture/fixture.pem' '--ssl-cert=/fixture/fixture.pem' '--ssl-key=/fixture/fixture.key'
    Assert-Native 'Fixture MySQL creation failed.'
    $createdDb = $true
    $ready = $false
    for ($i=0; $i -lt 60 -and -not $ready; $i++) {
        $ready = (Invoke-DockerQuiet exec $mysql sh -c 'export MYSQL_PWD=$MYSQL_ROOT_PASSWORD; mysqladmin -uroot --protocol=tcp ping --silent') -eq 0
        if (-not $ready) { Start-Sleep -Seconds 1 }
    }
    if (-not $ready) {
        docker inspect --format 'DB_FIXTURE_STATE={{.State.Status}} OOM={{.State.OOMKilled}}' $mysql
        docker logs $mysql 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match 'SSL|permission|denied|ERROR|Aborting' } | Select-Object -Last 12
        throw 'MySQL fixture did not start.'
    }
    $stage = 'FixturePreparation'
    $dbPassword = $env:SPRING_DATASOURCE_PASSWORD
    $null = Invoke-FixtureSql "CREATE DATABASE $schema CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci; CREATE USER 'fixture_migrator'@'%' IDENTIFIED BY '$dbPassword'; CREATE USER 'fixture_dml'@'%' IDENTIFIED BY '$dbPassword' REQUIRE SSL; GRANT ALL ON $schema.* TO 'fixture_migrator'@'%'; GRANT TRIGGER ON $schema.* TO 'fixture_migrator'@'%'; SET GLOBAL log_bin_trust_function_creators = ON; GRANT SELECT,INSERT,UPDATE,DELETE ON $schema.* TO 'fixture_dml'@'%';"
    $dbPassword = $null
    $jdbc = 'jdbc:mysql://{0}:3306/{1}' -f $dns,$schema
    $offlineBeans = @('--env','APP_JWT_SECRET','--env','CLOUDINARY_CLOUD_NAME=unused-fixture',
        '--env','CLOUDINARY_API_KEY=unused-fixture','--env','CLOUDINARY_API_SECRET=unused-fixture')
    docker run --rm --pull never --log-driver none --network $network --memory 600m @offlineBeans --env SPRING_DATASOURCE_PASSWORD --env SPRING_DATASOURCE_USERNAME=fixture_migrator --env "SPRING_DATASOURCE_URL=$($jdbc)?sslMode=DISABLED&allowPublicKeyRetrieval=true" --env APP_FLYWAY_ENABLED=true $image --spring.main.web-application-type=none *> $null
    Assert-Native 'Migration on the empty synthetic fixture failed.'
    $stage = 'LocalProductionStart'
    $null = docker run -d --pull never --log-driver none --name $app --network $network --memory 512m --publish '127.0.0.1::8080' --mount $caMount @offlineBeans --env SPRING_DATASOURCE_PASSWORD --env SPRING_DATASOURCE_USERNAME=fixture_dml --env "SPRING_DATASOURCE_URL=$jdbc" --env SPRING_PROFILES_ACTIVE=production --env APP_FLYWAY_ENABLED=false $image
    Assert-Native 'Local candidate start failed.'
    $createdApp = $true
    $bound = docker port $app 8080/tcp
    $uri = "http://$bound/actuator/health"
    "RECONNECT_FIXTURE_READY ms=$(Get-Health $uri)"
    $stage = 'PoolReconnect'
    $poolQuery = "SELECT ID FROM information_schema.PROCESSLIST WHERE USER='fixture_dml' AND DB='$schema' ORDER BY ID;"
    $initial = @(Invoke-FixtureSql $poolQuery)
    if ($initial.Count -lt 1 -or @($initial | Where-Object { $_ -notmatch '^\d+$' }).Count -gt 0) {
        throw 'No isolated pool sessions to replace.'
    }
    foreach ($connection in $initial) { $null = Invoke-FixtureSql "KILL CONNECTION $connection;" }
    $recovered = Get-Health $uri
    $replacement = @(Invoke-FixtureSql $poolQuery)
    if ($replacement.Count -lt 1 -or @($replacement | Where-Object { $_ -in $initial }).Count -gt 0) {
        throw 'Pool still points to fixture sessions that should have closed.'
    }
    "RECONNECT HTTP=200 recovery_ms=$recovered replaced=$($initial.Count) fresh=$($replacement.Count)"
} catch {
    Write-Host "RECONNECT_FAILED_STAGE=$stage"
    throw
} finally {
    foreach ($name in $nativeSecretNames) { [Environment]::SetEnvironmentVariable($name,$null,'Process') }
    if ($createdApp) { docker rm -f $app *> $null }
    if ($createdDb) { docker rm -f $mysql *> $null }
    if ($createdNetwork) { docker network rm $network *> $null }
    if (Test-Path -LiteralPath $folder) { Remove-Item -LiteralPath $folder -Recurse -Force }
}
