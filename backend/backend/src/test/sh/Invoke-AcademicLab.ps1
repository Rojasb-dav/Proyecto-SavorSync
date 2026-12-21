# Run from backend/backend after staging the offline test classpath.
[CmdletBinding()]
param([ValidateSet('Probe','Suite')] [string]$Mode='Probe')
$ErrorActionPreference='Stop'
$db='savorsync-demo03-qa-82a0c1b7'
$network=docker inspect --format '{{.HostConfig.NetworkMode}}' $db
if ($LASTEXITCODE -or $network -ne 'none') { throw 'Expected the isolated synthetic demo03 lab.' }
$dir=(Resolve-Path build/demo4-runtime).Path
$entry=if($Mode -eq 'Probe'){'co.edu.umb.foodies.backend.DemoMigrationProbe'}else{'ReferenceLauncher'}
$name='savorsync-academic-qa-'+[guid]::NewGuid().ToString('N').Substring(0,8)
try {
    $env:SAVORSYNC_SESSION_MYSQL_USER='demo03'
    $env:SAVORSYNC_SESSION_MYSQL_URL='jdbc:mysql://127.0.0.1:3306/foodies_db?sslMode=DISABLED&allowPublicKeyRetrieval=true'
    $env:SAVORSYNC_SESSION_MYSQL_PASSWORD=docker exec $db printenv MYSQL_PASSWORD
    if($LASTEXITCODE -or !$env:SAVORSYNC_SESSION_MYSQL_PASSWORD){throw 'Missing synthetic fixture.'}
    $ErrorActionPreference='Continue'
    docker run --pull never --network "container:$db" --name $name -v "$($dir):/qa:ro" `
      -e SAVORSYNC_SESSION_MYSQL_PASSWORD -e SAVORSYNC_SESSION_MYSQL_USER -e SAVORSYNC_SESSION_MYSQL_URL `
      -e APP_FLYWAY_ENABLED=true -e SAVORSYNC_V36D3A_REFERENCE=true --entrypoint java savorsync-backend:v36c-local `
      -javaagent:/qa/lib/mockito-core-5.23.0.jar -Xmx620m -cp '/qa/classes:/qa/lib/*' $entry 2>&1 |
        ForEach-Object {
            if ("$_" -match '^(PROBE |JUNIT|Error: Could not find|SQL State|Error Code)') { "$_" }
            elseif("$_" -match '^Caused by: ([a-zA-Z0-9.]+Exception)') { $Matches[1] }
        } | Select-Object -Last 40
    $result=$LASTEXITCODE
} finally {
    $env:SAVORSYNC_SESSION_MYSQL_PASSWORD=$null
}
exit $result
