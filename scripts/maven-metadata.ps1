param(
    [Parameter(Mandatory)][string]$Bundle,
    [Parameter(Mandatory)][string]$Existing
)
$ErrorActionPreference = 'Stop'
$properties = ConvertFrom-StringData (Get-Content -LiteralPath "$Bundle/gradle.properties" -Raw)
$version = $properties.version
foreach ($artifact in Get-ChildItem -LiteralPath "$Bundle/maven/com/khazoda" -Directory) {
    $file = Join-Path $artifact.FullName 'maven-metadata.xml'
    $previous = "$Existing/com/khazoda/$($artifact.Name)/maven-metadata.xml"
    $versions = @()
    if (Test-Path -LiteralPath $previous) {
        [xml]$old = Get-Content -LiteralPath $previous -Raw
        if ($old.metadata.groupId -ne 'com.khazoda' -or $old.metadata.artifactId -ne $artifact.Name) {
            throw "Invalid remote metadata: $previous"
        }
        $versions = @($old.metadata.versioning.versions.version)
    }
    $versions = @($versions + $version | Sort-Object -Unique)
    # versioning format check (major.minor.patch+MinecraftVersion)
    $versions = @($versions | Sort-Object { [version]($_.Split('+')[0]) }, { [version]($_.Split('+')[1]) })
    $latest = $versions[-1]
    [xml]$metadata = '<metadata><groupId>com.khazoda</groupId><artifactId/><versioning><latest/><release/><versions/><lastUpdated/></versioning></metadata>'
    $metadata.metadata.artifactId = $artifact.Name
    $metadata.metadata.versioning.latest = $latest
    $metadata.metadata.versioning.release = $latest
    $metadata.metadata.versioning.lastUpdated = [DateTime]::UtcNow.ToString('yyyyMMddHHmmss')
    foreach ($value in $versions) {
        $element = $metadata.CreateElement('version')
        $element.InnerText = $value
        $metadata.SelectSingleNode("/metadata/versioning/versions").AppendChild($element) | Out-Null
    }
    $metadata.Save($file)
    foreach ($algorithm in 'MD5', 'SHA1', 'SHA256', 'SHA512') {
        Set-Content -LiteralPath "$file.$($algorithm.ToLowerInvariant())" -Value (Get-FileHash -LiteralPath $file -Algorithm $algorithm).Hash.ToLowerInvariant() -NoNewline
    }
    "$($artifact.Name): $($versions -join ', ')"
}
