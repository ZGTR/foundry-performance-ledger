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

Run `scripts/promote.sh --check` to verify the successful Node 22 and 24 matrix
on the exact live `develop` revision. Open a promotion PR into `main` with the
checked revision as its head and include the run ID. Review the PR diff for
unrelated changes and compare its current head against the checked SHA before
merging through GitHub. Recheck any new revision.
