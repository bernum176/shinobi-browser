$ErrorActionPreference = "Stop"
$base = "http://127.0.0.1:7002"
$outDir = Join-Path $PSScriptRoot "test-results"
New-Item -ItemType Directory -Force $outDir | Out-Null

$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$results = [System.Collections.Generic.List[object]]::new()
$session = $null

function WD {
    param(
        [Parameter(Mandatory)][string]$Method,
        [Parameter(Mandatory)][string]$Path,
        [object]$Body = $null,
        [int]$RequestTimeout = 30
    )

    $p = @{
        Uri = "$base$Path"
        Method = $Method
        TimeoutSec = $RequestTimeout
        ErrorAction = "Stop"
    }

    if ($null -ne $Body) {
        $p.ContentType = "application/json"
        $p.Body = ConvertTo-Json -InputObject $Body -Depth 10 -Compress
    }

    Invoke-RestMethod @p
}

function Test-JS {
    param([string]$Name, [string]$Script)

    try {
        $r = WD -Method POST -Path "/session/$session/execute/sync" -Body @{
            script = $Script
            args = @()
        } -RequestTimeout 20

        $value = $r.value
        $passed = ($value -eq $true)

        $results.Add([pscustomobject]@{
            Test = $Name
            Result = if ($passed) { "PASS" } else { "FAIL" }
            Details = "Returned: $value"
        })

        Write-Host "$Name : $(if ($passed) {'PASS'} else {'FAIL'})" -ForegroundColor $(if ($passed) {'Green'} else {'Red'})
    }
    catch {
        $results.Add([pscustomobject]@{
            Test = $Name
            Result = "ERROR"
            Details = $_.Exception.Message
        })
        Write-Host "$Name : ERROR - $($_.Exception.Message)" -ForegroundColor Red
    }
}

try {
    Write-Host "Checking WebDriver..." -ForegroundColor Cyan
    WD -Method GET -Path "/status" -RequestTimeout 10 | Out-Null

    $created = WD -Method POST -Path "/session" -Body @{
        capabilities = @{
            alwaysMatch = @{
                browserName = "servo"
                acceptInsecureCerts = $true
                pageLoadStrategy = "none"
            }
        }
    } -RequestTimeout 45

    $session = $created.value.sessionId
    if (-not $session) { $session = $created.sessionId }
    if (-not $session) { throw "WebDriver did not return a session ID." }

    Write-Host "Session created: $session" -ForegroundColor Green

    WD -Method POST -Path "/session/$session/url" -Body @{
        url = "https://example.com/"
    } -RequestTimeout 45 | Out-Null

    Start-Sleep -Seconds 4

    $tests = @(
        @("JavaScript execution", "return 1+1===2;"),
        @("ES6 arrow functions", "return [1,2,3].map(x=>x*2).join(',')==='2,4,6';"),
        @("Promises", "return typeof Promise==='function';"),
        @("Async functions", "return (async()=>42) instanceof Function;"),
        @("Map and Set", "return new Map([['a',1]]).get('a')===1 && new Set([1,1]).size===1;"),
        @("DOM creation", "let e=document.createElement('div');e.id='shinobi-test';document.body.appendChild(e);let ok=document.getElementById('shinobi-test')===e;e.remove();return ok;"),
        @("DOM selectors", "return document.querySelector('body')!==null && document.querySelectorAll('*').length>0;"),
        @("DOM events", "let e=document.createElement('button'),n=0;e.addEventListener('click',()=>n++);e.click();return n===1;"),
        @("MutationObserver", "return typeof MutationObserver==='function';"),
        @("ResizeObserver", "return typeof ResizeObserver==='function';"),
        @("TextEncoder", "return typeof TextEncoder==='function' && new TextEncoder().encode('abc').length===3;"),
        @("URL API", "return new URL('/test','https://example.com').href==='https://example.com/test';"),
        @("Blob API", "return new Blob(['shinobi']).size===7;"),
        @("Fetch API", "return typeof fetch==='function';"),
        @("WebAssembly API", "return typeof WebAssembly==='object';"),
        @("LocalStorage", "try{localStorage.setItem('shinobi-test','123');let v=localStorage.getItem('shinobi-test');localStorage.removeItem('shinobi-test');return v==='123';}catch(e){return false;}"),
        @("SessionStorage", "try{sessionStorage.setItem('shinobi-test','456');let v=sessionStorage.getItem('shinobi-test');sessionStorage.removeItem('shinobi-test');return v==='456';}catch(e){return false;}"),
        @("Cookie handling", "try{document.cookie='shinobi_test=789; path=/';let ok=document.cookie.includes('shinobi_test=789');document.cookie='shinobi_test=; Max-Age=0; path=/';return ok;}catch(e){return false;}"),
        @("HTTPS protocol", "return location.protocol==='https:';"),
        @("Secure context", "return window.isSecureContext===true;"),
        @("Flexbox", "let e=document.createElement('div');e.style.display='flex';document.body.appendChild(e);let ok=getComputedStyle(e).display==='flex';e.remove();return ok;"),
        @("CSS Grid", "let e=document.createElement('div');e.style.display='grid';document.body.appendChild(e);let ok=getComputedStyle(e).display==='grid';e.remove();return ok;")
    )

    foreach ($t in $tests) {
        Test-JS -Name $t[0] -Script $t[1]
    }

    # Redirect test
    try {
        WD -Method POST -Path "/session/$session/url" -Body @{
            url = "https://httpbin.org/redirect/1"
        } -RequestTimeout 45 | Out-Null

        Start-Sleep -Seconds 5

        $r = WD -Method POST -Path "/session/$session/execute/sync" -Body @{
            script = "return location.href;"
            args = @()
        } -RequestTimeout 20

        $ok = ([string]$r.value -match '/get$')
        $results.Add([pscustomobject]@{
            Test = "HTTPS redirect"
            Result = if ($ok) {"PASS"} else {"FAIL"}
            Details = [string]$r.value
        })
    }
    catch {
        $results.Add([pscustomobject]@{
            Test = "HTTPS redirect"
            Result = "ERROR"
            Details = $_.Exception.Message
        })
    }

    # Back navigation test
    try {
        WD -Method POST -Path "/session/$session/url" -Body @{url="https://example.com/"} -RequestTimeout 30 | Out-Null
        Start-Sleep -Seconds 2
        WD -Method POST -Path "/session/$session/url" -Body @{url="https://www.wikipedia.org/"} -RequestTimeout 30 | Out-Null
        Start-Sleep -Seconds 3
        WD -Method POST -Path "/session/$session/back" -Body @{} -RequestTimeout 20 | Out-Null
        Start-Sleep -Seconds 2

        $r = WD -Method POST -Path "/session/$session/execute/sync" -Body @{
            script = "return location.hostname;"
            args = @()
        } -RequestTimeout 20

        $ok = ($r.value -eq "example.com")
        $results.Add([pscustomobject]@{
            Test = "Back navigation"
            Result = if ($ok) {"PASS"} else {"FAIL"}
            Details = [string]$r.value
        })
    }
    catch {
        $results.Add([pscustomobject]@{
            Test = "Back navigation"
            Result = "ERROR"
            Details = $_.Exception.Message
        })
    }
}
catch {
    Write-Host "RUNNER ERROR: $($_.Exception.Message)" -ForegroundColor Red
}
finally {
    if ($session) {
        try {
            WD -Method DELETE -Path "/session/$session" -RequestTimeout 10 | Out-Null
            Write-Host "Test session closed." -ForegroundColor Green
        }
        catch {
            Write-Warning "Session cleanup failed; WebDriver server remains running."
        }
    }

    $csv = Join-Path $outDir "engine-compatibility-$stamp.csv"
    $json = Join-Path $outDir "engine-compatibility-$stamp.json"

    $results | Export-Csv -NoTypeInformation -Encoding UTF8 -Path $csv
    $results | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 -Path $json

    Write-Host "`nRESULTS" -ForegroundColor Cyan
    $results | Format-Table Test, Result, Details -Wrap -AutoSize
    Write-Host "CSV: $csv"
    Write-Host "JSON: $json"
    Write-Host "Passed: $(@($results | Where-Object Result -eq 'PASS').Count)"
    Write-Host "Failed: $(@($results | Where-Object Result -eq 'FAIL').Count)"
    Write-Host "Errors: $(@($results | Where-Object Result -eq 'ERROR').Count)"
}
