# Changelog

## 1.0.0

Initial Hex release of `jido_chat_discord`.

### Features

- Adds the Discord adapter package for `jido_chat`.
- Provides the canonical `Jido.Chat.Discord.Adapter` implementation backed by `Nostrum`.
- Supports Discord message operations, gateway ingress, reactions, and file uploads.

<!-- changelog -->

## [v1.2.0](https://github.com/agentjido/jido_chat_discord/compare/v1.1.0...v1.2.0) (2026-12-24)




### Features:

* events: normalize Discord message lifecycle events (#21) by mikehostetler

### Bug Fixes:

* preserve incoming Discord reply context (#37) by mikehostetler

* deps: update Decimal to 3.1.2 for CVE-2026-97853 by mikehostetler

* deps: update Zoi and compatible Jido dependencies by mikehostetler

* deps: update mint for security advisory by mikehostetler

* deps: update Mint to 1.10.0 by mikehostetler

* preserve media kind without Discord MIME (#20) by mikehostetler

## [v1.1.0](https://github.com/agentjido/jido_chat_discord/compare/v1.0.0...v1.1.0) (2026-08-06)




### Features:

* discord: support fetch_media/2 (#14) by mikehostetler

### Bug Fixes:

* deps: update Mint for CVE-2026-59249 by mikehostetler
