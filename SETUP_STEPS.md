# Releasing Storm Chaser

(For you, the maintainer. You can delete this file from the repo whenever you like.)

## 1. One-time: VirusTotal key

Each release scans the Twitch plugin and the whole download on VirusTotal and
puts the links in the release notes. For that, GitHub needs a VirusTotal key:

1. Make a free account at https://www.virustotal.com and open your API key
   page (click your name > API key).
2. On GitHub, in the Storm-Chaser repo: **Settings > Secrets and variables >
   Actions > New repository secret**. Name it `VT_API_KEY` and paste the key.

Without the key, releases still build. The notes still contain the VirusTotal
links, but they only work once someone has uploaded that exact file to
virustotal.com.

## 2. Make a release

1. Update `CHANGELOG.md`, and the version in `twitch-plugin/CMakeLists.txt`
   (for example `1.0.0`). Push.
2. Push a matching tag (`v1.0.0`). The tag must match the version or the
   build stops.
3. GitHub Actions checks the scripts, builds the plugin, packs the mod zip,
   scans it on VirusTotal and makes a **draft** release.
4. Open the draft, check it, and publish it.

## 3. The mod site page

Upload the release zip. Use `docs/MOD_PAGE.md` as the page text, and replace the
two VirusTotal links in it with the ones from the GitHub release notes.

## If an antivirus flags the plugin

Report it as a false positive to that vendor. For Microsoft Defender:
https://www.microsoft.com/wdsi/filesubmission
