<div style="text-align: center;">

**To access the mod source, view the corresponding version's branch.**  
⚠️ The default branch only contains the publishing workflow.

</div>

![Mod Banner](https://cdn.modrinth.com/data/cached_images/c81efddce2ca8ba23592c85c0725113e45de71b2.png)


### Publishing *(GitHub Actions)*
`publish.yml` coordinates everything  
`plan.ps1` decides what branches, loaders and sites to publish  
`build.ps1` builds artifacts  
`maven-metadata.ps1` maven logic  
`build.gradle` mr/cf publish plugin config  
`PUBLISH_CHANGELOG.md` markdown release notes that get published to modrinth and curseforge  
