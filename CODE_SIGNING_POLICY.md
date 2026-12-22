# Code signing policy

Free code signing provided by [SignPath.io](https://about.signpath.io),
certificate by [SignPath Foundation](https://signpath.org).

## What is signed

Only `storm_twitch.asi`, the optional Twitch chat plugin, built by GitHub
Actions from the source in `twitch-plugin/` (`.github/workflows/build.yml`).
The rest of the mod is plain-text Luau scripts and assets, which aren't signed.
Nothing built elsewhere and no third-party binaries are signed. Only tagged
releases (`v*`) are signed, and every signing request is approved by hand.

## Team roles

| Role | Members |
| --- | --- |
| Committers and reviewers | [Repository owner](https://github.com/ANobody-59) |
| Approvers | [Repository owner](https://github.com/ANobody-59) |

- **Committers** may change the source without further review.
- **Reviewers** review every change from people who aren't committers.
- **Approvers** approve each signing request.

All members use multi-factor authentication on GitHub and SignPath.

## Privacy policy

This program will not transfer any information to other networked systems
unless specifically requested by the user or the person installing or operating
it. The Twitch plugin connects only to Twitch's public chat server
(`irc.chat.twitch.tv`) to read the chat of the channel the user types into
`storm_twitch.ini`, using an anonymous read-only login, and makes no connection
until a channel is set. Twitch's
[privacy notice](https://www.twitch.tv/p/legal/privacy-notice/) applies to its
chat service. The mod's scripts make no network connections.
