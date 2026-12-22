# Publishing Storm Chaser and getting the Twitch plugin signed

(For you, the maintainer. You can delete this file from the repo once you're done.)

## 1. Put the code on GitHub (done)

The code is at https://github.com/ANobody-59/Storm-Chaser. Still to do:

1. Turn on two-factor authentication on your GitHub account (SignPath
   requires it).
2. Open the **Actions** tab and check the "Build, check and release" run goes
   green (script check and plugin build).

## 2. Make a first (unsigned) release

SignPath only accepts projects that are already released.

1. Push a tag `v1.0.0` (or: Releases > Draft a new release > Choose a tag >
   `v1.0.0` > Publish). The workflow builds the full mod zip with an unsigned
   plugin and makes a **draft** release.
2. Check the draft, then publish it. Its text should describe the mod and link
   to the **Code signing policy**. This zip is also what you upload to the mod
   site.

## 3. Apply to SignPath Foundation

1. Apply at https://signpath.org (the "Apply" button). Point them at the repo.
2. If they accept, they set up a SignPath.io organization and project for you.
   Name the project `storm-chaser`, the signing policy
   `release-signing`, and the artifact configuration `initial` (or change those
   three names in `.github/workflows/build.yml` to match theirs).
3. Turn on MFA for your SignPath account.
4. In SignPath, connect the project to GitHub as a trusted build system, as
   their onboarding explains.

## 4. Add the SignPath details to GitHub

In the repo: **Settings > Secrets and variables > Actions**.

- **Secret** `SIGNPATH_API_TOKEN`: an API token for a SignPath CI user that
  may submit requests.
- **Variable** `SIGNPATH_ORGANIZATION_ID`: your SignPath organization ID (it's
  in the SignPath dashboard's web address).

## 5. Release signed builds

1. Raise the version in `twitch-plugin/CMakeLists.txt` (for example `1.0.1`),
   add a CHANGELOG.md entry, and push.
2. Push the matching tag (`v1.0.1`). The tag must match the CMake version or
   the build stops.
3. Approve the signing request in SignPath.
4. A draft GitHub release appears with the whole mod zipped, signed plugin
   included. Check it, publish it, and upload the same zip to the mod site.

## Even after signing

A new certificate starts with little reputation, so Windows SmartScreen or an
antivirus may still warn at first. If Microsoft Defender flags it, report a
false positive at https://www.microsoft.com/wdsi/filesubmission.
