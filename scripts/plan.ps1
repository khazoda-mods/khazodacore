param(
    [Parameter(Mandatory)][string]$BranchList,
    [Parameter(Mandatory)][string]$Versions,
    [ValidateSet('both', 'fabric', 'neoforge')][string]$Loader = 'both',
    [switch]$Modrinth,
    [switch]$CurseForge,
    [switch]$Maven,
    [string]$Changelog
)
$ErrorActionPreference = 'Stop'
if (!$Modrinth -and !$CurseForge -and !$Maven) { throw 'Select at least one publishing destination.' }
if ([string]::IsNullOrWhiteSpace($Changelog)) {
    $changelogFile = Join-Path $PSScriptRoot '../PUBLISH_CHANGELOG.md'
    if (Test-Path -LiteralPath $changelogFile -PathType Leaf) {
        $Changelog = Get-Content -LiteralPath $changelogFile -Raw -Encoding utf8
    }
}
if (($Modrinth -or $CurseForge) -and [string]::IsNullOrWhiteSpace($Changelog)) {
    throw 'Enter a changelog or fill in PUBLISH_CHANGELOG.md for Modrinth/CurseForge.'
}

$available = @(Get-Content -LiteralPath $BranchList | ForEach-Object { ConvertFrom-Json $_ } |
    Where-Object { $_.name -match '^\d+\.\d+(\.\d+)?$' } |
    Sort-Object { [version]$_.name })
$requested = if ($Versions.Trim() -eq 'all') { @($available.name) } else {
    @($Versions.Split(',') | ForEach-Object { $_.Trim() } | Select-Object -Unique)
}
if (!$requested.Count) { throw 'Select at least one Minecraft branch.' }
foreach ($name in $requested) {
    if ($name -notin $available.name) { throw "Unknown Minecraft branch: $name" }
}
$branches = @($available | Where-Object { $_.name -in $requested })
$loaders = if ($Loader -eq 'both') { @('fabric', 'neoforge') } else { @($Loader) }
$sites = @()
if ($Modrinth) { $sites += 'modrinth' }
if ($CurseForge) { $sites += 'curseforge' }

$builds = @($branches | ForEach-Object { @{ branch = $_.name; sha = $_.sha } })
$uploads = @(foreach ($branch in $branches) {
    foreach ($site in $sites) {
        foreach ($platform in $loaders) {
            @{ branch = $branch.name; site = $site; loader = $platform }
        }
    }
})
"builds=$(ConvertTo-Json -InputObject @{ include = $builds } -Depth 4 -Compress)"
"uploads=$(ConvertTo-Json -InputObject @{ include = $uploads } -Depth 4 -Compress)"
