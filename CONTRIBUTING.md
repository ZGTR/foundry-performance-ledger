# Contributing

- `npm test` builds and runs every test (Node's built-in runner, no other tooling).
- Keep the core free of I/O: anything that touches the file system, a clock, the network or the
  console is a port in `src/ports.ts` with an adapter in `src/adapters`, wired in
  `src/app/container.ts`.
- New behaviour after a change (a recorded experiment, a merge) is announced as an event in
  `src/events.ts`; side effects subscribe to it rather than being called by the use case.
- A change to the rendered Markdown must keep `test/integration.test.ts`'s compatibility check
  green, or explain in the pull request why existing ledgers will render differently.
- Record performance claims about this tool in its own ledger. Yes, really.

## Landing and release

Open changes against `develop` and merge the reviewed PR after its Node 22 and 24
checks pass. The push to `develop` runs the same matrix for the integrated commit.

Fetch `origin` and run `scripts/promote.sh --check` from the checked `develop`
revision. A release maintainer can then run `scripts/promote.sh --apply`. The
script requires the successful matrix on the exact live `develop` commit and
fast-forwards `main` to it using the configured Git hooks. If the trunks
diverge, integrate the missing changes through a reviewed PR before promoting.
