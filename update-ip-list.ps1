<#
.SYNOPSIS
  Appends entries to ip-list.txt in the pan-edl-iplist GitHub repo via the
  Contents API (fetches the existing list, adds the new lines, pushes the result).

.EXAMPLE
  $env:GITHUB_TOKEN = "github_pat_xxxx"
  .\update-ip-list.ps1 -LocalFile .\new-ip-list.txt

.EXAMPLE
  $env:GITHUB_TOKEN = "github_pat_xxxx"
  .\update-ip-list.ps1 -Lines "198.51.100.10", "203.0.113.0/24"
#>
[CmdletBinding(DefaultParameterSetName = "FromContent")]
param(
    [string]$Token = $env:GITHUB_TOKEN,
    [string]$Owner = "iwdemo2019-ui",
    [string]$Repo = "pan-edl-iplist",
    [string]$File = "ip-list.txt",

    [Parameter(ParameterSetName = "FromFile", Mandatory = $true)]
    [string]$LocalFile,

    [Parameter(ParameterSetName = "FromContent", Mandatory = $true)]
    [string[]]$Lines
)

if (-not $Token) {
    throw "No GitHub token provided. Set `$env:GITHUB_TOKEN or pass -Token."
}

$headers = @{
    Authorization = "Bearer $Token"
    Accept        = "application/vnd.github+json"
}
$apiUrl = "https://api.github.com/repos/$Owner/$Repo/contents/$File"

$current = Invoke-RestMethod -Uri $apiUrl -Headers $headers -Method Get
$sha = $current.sha
$existingContent = [System.Text.Encoding]::UTF8.GetString(
    [Convert]::FromBase64String($current.content -replace '\s', '')
).TrimEnd("`r", "`n")

if ($PSCmdlet.ParameterSetName -eq "FromFile") {
    $newContent = (Get-Content -Path $LocalFile -Raw -Encoding UTF8).TrimEnd("`r", "`n")
}
else {
    $newContent = $Lines -join "`n"
}

if ($existingContent) {
    $content = "$existingContent`n$newContent`n"
}
else {
    $content = "$newContent`n"
}
$contentB64 = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($content))

$body = @{
    message = "Append to IP list"
    content = $contentB64
    sha     = $sha
} | ConvertTo-Json

$result = Invoke-RestMethod -Uri $apiUrl -Headers $headers -Method Put -Body $body -ContentType "application/json"
Write-Host "Updated $File at commit $($result.commit.sha)"
