# 把 D:\data\market\latest.json 推到 GitHub 仓库 laydr3am37/market-data（public/latest.json）
# token 放在 D:\data\github-token.txt（纯文本一行，不要提交到仓库、不要发给别人）
# 用法：在 TeleAgent 定时任务最后一步运行本脚本，或在 PowerShell 里直接运行
#   powershell -ExecutionPolicy Bypass -File D:\data\market\push.ps1

$ErrorActionPreference = 'Stop'

$repo   = 'laydr3am37/market-data'
$path   = 'public/latest.json'
$local  = 'D:\data\market\latest.json'
$tokFile = 'D:\data\github-token.txt'

if (-not (Test-Path $tokFile)) { Write-Host 'NO TOKEN: D:\data\github-token.txt 不存在'; exit 1 }
$token = (Get-Content $tokFile -Raw).Trim()
if (-not $token) { Write-Host 'NO TOKEN: token 文件是空的'; exit 1 }
if (-not (Test-Path $local)) { Write-Host "NO DATA: $local 不存在"; exit 1 }

$headers = @{
  'Authorization' = "Bearer $token"
  'Accept'        = 'application/vnd.github+json'
  'User-Agent'    = 'market-data-push'
}
$api = "https://api.github.com/repos/$repo/contents/$path"

# 先取当前 SHA（文件不存在则走新建流程）
$sha = $null
try {
  $cur = Invoke-RestMethod -Uri $api -Headers $headers -Method Get
  $sha = $cur.sha
} catch {
  if ($_.Exception.Response.StatusCode.value__ -ne 404) { throw }
}

$bytes   = [System.IO.File]::ReadAllBytes($local)
$content = [Convert]::ToBase64String($bytes)
$body = @{
  message = "update market data $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
  content = $content
}
if ($sha) { $body.sha = $sha }

Invoke-RestMethod -Uri $api -Headers $headers -Method Put -Body ($body | ConvertTo-Json -Depth 5) -ContentType 'application/json' | Out-Null
Write-Host "PUSHED OK $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
