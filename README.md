all github action publish logic is on this branch

`publish.yml` coordinates everything
`plan.ps1` decides what branches, loaders and sites to publish
`build.ps1` builds artifacts
`maven-metadata.ps1` maven logic
`build.gradle` mr/cf publish plugin config
`PUBLISH_CHANGELOG.md` markdown release notes that get published to modrinth and curseforge
