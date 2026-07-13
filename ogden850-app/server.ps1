# Ogden 850 HTTP Server - Run this to access from iOS via local network
param([int]$Port=8080)

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://+:$Port/")

try {
    $listener.Start()
    $ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notmatch 'Loopback' -and $_.IPAddress -notmatch '^169\.' } | Select-Object -First 1).IPAddress
    if (-not $ip) { $ip = 'localhost' }

    Write-Host "=========================================" -ForegroundColor Cyan
    Write-Host " Ogden 850 - HTTP Server Running" -ForegroundColor Yellow
    Write-Host "=========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host " Open this URL on your iPhone/iPad:" -ForegroundColor Green
    Write-Host "   http://${ip}:$Port" -ForegroundColor White
    Write-Host ""
    Write-Host " Then: Share -> Add to Home Screen" -ForegroundColor Gray
    Write-Host ""
    Write-Host " Press Ctrl+C to stop the server" -ForegroundColor Gray
    Write-Host "=========================================" -ForegroundColor Cyan

    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response

        $path = $request.Url.LocalPath
        if ($path -eq '/' -or $path -eq '') { $path = '/index.html' }

        $filePath = Join-Path $root $path.TrimStart('/')

        if (Test-Path $filePath -PathType Leaf) {
            $content = [System.IO.File]::ReadAllBytes($filePath)
            $ext = [System.IO.Path]::GetExtension($filePath).ToLower()
            $mime = switch ($ext) {
                '.html' { 'text/html; charset=utf-8' }
                '.json' { 'application/json' }
                '.js'   { 'application/javascript' }
                '.svg'  { 'image/svg+xml' }
                default { 'application/octet-stream' }
            }
            $response.ContentType = $mime
            $response.ContentLength64 = $content.Length
            $response.OutputStream.Write($content, 0, $content.Length)
        } else {
            $response.StatusCode = 404
            $msg = [System.Text.Encoding]::UTF8.GetBytes('404 Not Found')
            $response.ContentLength64 = $msg.Length
            $response.OutputStream.Write($msg, 0, $msg.Length)
        }
        $response.OutputStream.Close()
    }
} catch [System.Net.HttpListenerException] {
    if ($_.Exception.Message -match 'Access is denied') {
        Write-Host "ERROR: Need admin rights. Run PowerShell as Administrator and try:" -ForegroundColor Red
        Write-Host "  netsh http add urlacl url=http://+:$Port/ user=Everyone" -ForegroundColor Yellow
        Write-Host "Or use a different port: .\server.ps1 3000" -ForegroundColor Yellow
    } else {
        Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    }
} finally {
    $listener.Stop()
}
