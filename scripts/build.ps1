param(
    [Parameter(Mandatory)][string]$Source,
    [Parameter(Mandatory)][string]$Bundle,
    [Parameter(Mandatory)][string]$Branch,
    [ValidateSet('both', 'fabric', 'neoforge')][string]$Loader = 'both',
    [switch]$Maven,
    [switch]$Offline
)
$ErrorActionPreference = 'Stop'
$Source = (Resolve-Path -LiteralPath $Source).Path
$Bundle = [IO.Path]::GetFullPath($Bundle)
if (Test-Path -LiteralPath $Bundle) { throw "Bundle already exists: $Bundle" }
$properties = ConvertFrom-StringData (Get-Content -LiteralPath "$Source/gradle.properties" -Raw)
$version = $properties.version
if ($properties.minecraft_version -ne $Branch -or $version -notmatch "^\d+\.\d+\.\d+\+$([regex]::Escape($Branch))$" -or $properties.mod_id -ne 'khazodacore') {
    throw "Minecraft branch $Branch does not match release metadata ($version)."
}
$games = if ($properties.publish_game_versions) { $properties.publish_game_versions.Split(',').Trim() } else { @($Branch) }
if ($Branch -notin $games -or @($games | Where-Object { $_ -notmatch ("^" + [regex]::Escape($Branch) + "(\.\d+)?$") }).Count) {
    throw 'Invalid publish_game_versions.'
}
$loaders = @(if ($Loader -eq 'both') { 'fabric', 'neoforge' } else { $Loader })
$tasks = @(if ($Maven) { ':common:publish'; $loaders | ForEach-Object { ":${_}:publish" } } else { $loaders | ForEach-Object { ":${_}:jar" } })
if ($Offline) { $tasks += '--offline' }
Push-Location $Source
try {
    $wrapper = if ($IsWindows) { '.\gradlew.bat' } else { './gradlew' }
    & $wrapper @tasks --console plain --build-cache
    if ($LASTEXITCODE) { throw "Gradle failed: $LASTEXITCODE" }
} finally { Pop-Location }

New-Item -ItemType Directory -Path "$Bundle/jars" -Force | Out-Null
Copy-Item -LiteralPath "$Source/gradle.properties" -Destination $Bundle
foreach ($platform in $loaders) {
    $name = "khazodacore-$platform-$version.jar"
    $jar = "$Source/export/$name"
    $zip = [IO.Compression.ZipFile]::OpenRead($jar)
    try {
        $entry = if ($platform -eq 'fabric') { 'fabric.mod.json' } else { 'META-INF/neoforge.mods.toml' }
        $reader = [IO.StreamReader]::new($zip.GetEntry($entry).Open())
        try { $descriptor = $reader.ReadToEnd() } finally { $reader.Dispose() }
        if ($platform -eq 'fabric') {
            $metadata = $descriptor | ConvertFrom-Json
            if ($metadata.id -ne 'khazodacore' -or $metadata.version -ne $version -or !$metadata.depends.'fabric-api') {
                throw "Invalid Fabric metadata in $name"
            }
        } elseif ($descriptor -notmatch ('(?m)^version\s*=\s*"' + [regex]::Escape($version) + '"') -or $descriptor -notmatch '(?m)^modId\s*=\s*"khazodacore"') {
            throw "Invalid NeoForge metadata in $name"
        }
    } finally { $zip.Dispose() }
    Copy-Item -LiteralPath $jar -Destination "$Bundle/jars/"
}

if ($Maven) {
    foreach ($platform in @('common') + $loaders) {
        $artifact = "khazodacore-$platform"
        $root = "$Source/build/maven-repo/com/khazoda/$artifact"
        $destination = "$Bundle/maven/com/khazoda/$artifact"
        New-Item -ItemType Directory -Path $destination -Force | Out-Null
        foreach ($suffix in '.jar', '.pom', '.module', '-sources.jar', '-javadoc.jar') {
            if (!(Test-Path -LiteralPath "$root/$version/$artifact-$version$suffix" -PathType Leaf)) {
                throw "Missing Maven artifact: $artifact-$version$suffix"
            }
        }
        [xml]$pom = Get-Content -LiteralPath "$root/$version/$artifact-$version.pom" -Raw
        $module = Get-Content -LiteralPath "$root/$version/$artifact-$version.module" -Raw | ConvertFrom-Json
        if ($pom.project.groupId -ne 'com.khazoda' -or $pom.project.artifactId -ne $artifact -or $pom.project.version -ne $version -or
            $module.component.group -ne 'com.khazoda' -or $module.component.module -ne $artifact -or $module.component.version -ne $version) {
            throw "Invalid Maven coordinates for $artifact."
        }
        if ($platform -ne 'common' -and (Get-FileHash "$root/$version/$artifact-$version.jar").Hash -ne (Get-FileHash "$Bundle/jars/$artifact-$version.jar").Hash) {
            throw "Maven and site artifacts differ for $artifact."
        }
        Copy-Item -LiteralPath "$root/$version" -Destination $destination -Recurse
    }
}

"Built $Branch ($version): $($loaders -join ', ')"
Get-ChildItem "$Bundle/jars" -File | Get-FileHash -Algorithm SHA256 | Format-Table
