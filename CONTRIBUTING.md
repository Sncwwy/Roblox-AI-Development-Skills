# Contributing

Thanks for wanting to help. Bug reports, tuning tweaks and new skills are all welcome.

## Reporting a problem

Open an issue with:

- which skill or asset it is about
- what you expected and what happened (a short clip or screenshot helps a lot)
- your setup: R6 or R15, StreamingEnabled on or off, and any console errors

## Sending a change

1. Fork the repo and make a branch.
2. Sync it into a test place with [Rojo](https://rojo.space) (`rojo serve`) and try the skill in a playtest.
3. Keep one skill or fix per pull request, and say in the description how you tested it.

## Adding a skill

Follow the layout the existing skills use:

- `src/shared/<Name>.luau`: the client visual and the timings the server needs, as one module.
- `src/server/<Name>Server.server.luau`: validates the cast (cooldown, range, alive) and applies the gameplay.
- `src/client/<Name>Client.client.luau`: plays the visual when the server announces a cast, plus a test key.
- A `RemoteEvent` entry for the skill in `default.project.json`.
- A section in `docs/skills.md`.

The server is the authority: never trust a position or a hit list sent by a client.

## Licensing

By contributing you agree your contribution is released under the repo's [MIT license](LICENSE). Don't submit code or art you don't have the right to share.
