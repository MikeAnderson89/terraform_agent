# Proves the sandbox runs Terraform and Checkov with no network, and that containment holds.
# Usage: .\sandbox\smoke.ps1 [-Image tf-sandbox:0.1]
param([string]$Image = 'tf-sandbox:0.1')
$ErrorActionPreference = 'Continue'
$smoke = Join-Path $PSScriptRoot 'smoke'
$allOk = $true

foreach ($fixture in 'gcp', 'azure', 'unmirrored') {
    $work = Join-Path $env:TEMP ("tfsbx-$fixture-" + [guid]::NewGuid().ToString('N').Substring(0, 6))
    New-Item -ItemType Directory -Path $work | Out-Null
    Copy-Item -Path (Join-Path $smoke "$fixture\*") -Destination $work

    $id = docker run -d --network none --read-only `
        --tmpfs /tmp:rw,size=256m,mode=1777 `
        --tmpfs /tmp/tf-data:rw,exec,size=1g,mode=1777 `
        --cap-drop ALL --security-opt no-new-privileges `
        --pids-limit 256 --memory 3g --cpus 2 `
        -v "${smoke}:/repo:ro" -v "${work}:/work/out:rw" `
        $Image

    Write-Host "`n=== $fixture ==="
    docker exec $id sh /repo/selftest.sh $fixture
    if ($LASTEXITCODE -ne 0) { $allOk = $false }

    docker rm -f $id | Out-Null
    Remove-Item -Recurse -Force $work
}

if ($allOk) { Write-Host "`nSMOKE TEST PASSED" -ForegroundColor Green }
else { Write-Host "`nSMOKE TEST FAILED" -ForegroundColor Red; exit 1 }
