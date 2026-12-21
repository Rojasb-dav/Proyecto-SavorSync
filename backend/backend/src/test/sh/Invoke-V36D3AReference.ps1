[CmdletBinding()]
param(
    [ValidateSet('8.0','8.4')][string]$Engine,
    [string]$Run = '20261207-ref'
)
$ErrorActionPreference = 'Stop'
if (-not $Engine) { throw 'Choose -Engine 8.0 or 8.4.' }
if ($Run -notmatch '^[a-z0-9-]+$') { throw 'Use a lowercase laboratory identifier.' }
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Set-Location $root
$expected = 'b7712cd5bbea964d86d0423cf97b63ba4c04dfb2'
if ((git rev-parse HEAD) -ne $expected -or (git branch --show-current) -ne 'fix/savorsync-remediation-v3') {
    throw 'Unexpected branch or baseline.'
}
$suffix = $Engine.Replace('.','')
$port = 3306
$name = "savorsync-v36d3a-$Run-mysql$suffix"
$volume = "$name-data"
$network = "$name-net"
if ((docker ps -a --filter "name=^/$name$" --format '{{.Names}}') -or
    (docker volume ls --filter "name=^$volume$" --format '{{.Name}}') -or
    (docker network ls --filter "name=^$network$" --format '{{.Name}}')) {
    throw 'Laboratory identifier already exists. Choose a new -Run.'
}
& .\gradlew.bat --offline --no-daemon --max-workers=2 --init-script src/test/sh/v36d3a-runner.init.gradle stageV36D3ARunner
if ($LASTEXITCODE -ne 0) { throw 'Offline test staging failed.' }
$runtime = (Resolve-Path 'build/v36d3a-runtime').Path
$runnerImage = 'savorsync-backend:v36c-local'
if ((docker image inspect --format '{{.Id}}' $runnerImage) -ne 'sha256:78ecd51601257d4bb9b958d0e0aa1808dff71a2a6472a4ef233a7148a8bdb4ee') {
    throw 'The approved runtime image is required.'
}
$mysqlImage = 'mysql:' + $Engine
docker image inspect --format '{{.Id}}' $mysqlImage
if ($LASTEXITCODE -ne 0) { throw 'Required local image is missing.' }
$env:MYSQL_ROOT_PASSWORD = [Guid]::NewGuid().ToString('N')
$env:MYSQL_PASSWORD = [Guid]::NewGuid().ToString('N')
$started = $false
try {
    docker network create --internal --label org.savorsync.audit=v36d3a $network
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the isolated network.' }
    docker volume create --label org.savorsync.audit=v36d3a $volume
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the fixture volume.' }
    docker run -d --pull never --name $name --label org.savorsync.audit=v36d3a --network $network --memory 650m --mount "source=$volume,target=/var/lib/mysql" --env MYSQL_ROOT_PASSWORD --env MYSQL_PASSWORD --env MYSQL_DATABASE=foodies_db --env MYSQL_USER=fixture_app $mysqlImage '--character-set-server=utf8mb4' '--collation-server=utf8mb4_unicode_ci' '--skip-log-bin'
    if ($LASTEXITCODE -ne 0) { throw 'Could not start fixture MySQL.' }
    $started = $true
    $ready = $false
    for ($i=0; $i -lt 75 -and -not $ready; $i++) {
        $ErrorActionPreference = 'Continue'
        docker exec $name sh -c 'export MYSQL_PWD=$MYSQL_ROOT_PASSWORD; mysqladmin -uroot --protocol=tcp --silent ping' *> $null
        $ready = $LASTEXITCODE -eq 0
        $ErrorActionPreference = 'Stop'
        if (-not $ready) { Start-Sleep -Seconds 1 }
    }
    if (-not $ready) { throw 'MySQL did not become ready.' }
    docker exec $name mysqld --version
    docker inspect --format 'PUBLISH={{json .HostConfig.PortBindings}}' $name
    $env:SAVORSYNC_SESSION_MYSQL_URL = "jdbc:mysql://127.0.0.1:$port/foodies_db?sslMode=DISABLED&allowPublicKeyRetrieval=true"
    $env:SAVORSYNC_SESSION_MYSQL_USER = 'fixture_app'
    $env:SAVORSYNC_SESSION_MYSQL_PASSWORD = $env:MYSQL_PASSWORD
    $env:SAVORSYNC_RUN_MYSQL_MIGRATION_VALIDATION = 'false'
    $env:SAVORSYNC_V35B_DML_TEST = 'false'
    $env:SAVORSYNC_V33_MYSQL84_TEST = 'false'
    $env:SAVORSYNC_V36D3A_REFERENCE = 'true'
    $envNames = @('SAVORSYNC_SESSION_MYSQL_URL','SAVORSYNC_SESSION_MYSQL_USER','SAVORSYNC_SESSION_MYSQL_PASSWORD',
        'SAVORSYNC_RUN_MYSQL_MIGRATION_VALIDATION','SAVORSYNC_V35B_DML_TEST','SAVORSYNC_V33_MYSQL84_TEST','SAVORSYNC_V36D3A_REFERENCE')
    $pass = @()
    foreach ($key in $envNames) { $pass += @('--env', $key) }
    $command = 'for agent in /qa/lib/mockito-core-*.jar; do break; done; exec java -javaagent:$agent -Xmx440m -cp /qa/classes:/qa/lib/* ReferenceLauncher'
    docker run --pull never --name "$name-runner" --label org.savorsync.audit=v36d3a --network "container:$name" --memory 700m --workdir /qa --mount "type=bind,source=$runtime,target=/qa,readonly" @pass --entrypoint sh $runnerImage -c $command |
        ForEach-Object { $_ -replace '(Using generated security password:).*', '$1 [synthetic value redacted]' }
    $code = $LASTEXITCODE
    "LAB=$name JDBC_LOOPBACK=$port JUNIT_EXIT=$code"
    exit $code
} finally {
    foreach ($key in @('MYSQL_ROOT_PASSWORD','MYSQL_PASSWORD','SAVORSYNC_SESSION_MYSQL_URL',
        'SAVORSYNC_SESSION_MYSQL_USER','SAVORSYNC_SESSION_MYSQL_PASSWORD',
        'SAVORSYNC_RUN_MYSQL_MIGRATION_VALIDATION','SAVORSYNC_V35B_DML_TEST','SAVORSYNC_V33_MYSQL84_TEST','SAVORSYNC_V36D3A_REFERENCE')) {
        Remove-Item ("Env:" + $key) -ErrorAction SilentlyContinue
    }
    if ($started) { docker stop $name }
}
