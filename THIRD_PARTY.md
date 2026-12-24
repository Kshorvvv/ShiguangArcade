# Third-party notices

## Ruffle

[Project](https://github.com/ruffle-rs/ruffle) · [npm package](https://www.npmjs.com/package/@ruffle-rs/ruffle) · MIT OR Apache-2.0

Copyright (c) 2018 Ruffle LLC and Ruffle contributors.

The build downloads two versions of the self-hosted Ruffle web player from npm.
[Tools/fetch-ruffle.sh](Tools/fetch-ruffle.sh) pins the SHA-256 digests.
Neither archive is tracked in this repository. The app contains the JavaScript
loaders, WebAssembly modules and the original license texts under
`Contents/Resources/engine/`.

| Version | Use and changes | Bundled license files |
| --- | --- | --- |
| 0.8.0 | General player. Browser.swift adapts the loader in memory for local modules, preload, media and socket routing. | `LICENSE_MIT`, `LICENSE_APACHE` |
| 0.7.0 | Compatibility player for a specific game frame. Tools/journey-engine.py combines the JS chunks and adjusts module names, asset loading and socket routing. | `LICENSE_MIT_v7`, `LICENSE_APACHE_v7` |

The WebAssembly payloads are unchanged. Keep the upstream notices with
redistributed application bundles.

## Game websites

This independent project is unaffiliated with 4399, any game publisher or the
Ruffle project. Links open third-party websites. Their titles, trademarks,
games, graphics and services remain with their respective owners. The project
license covers the original application code, artwork and documentation.
No third-party games or saved sessions are distributed here.
