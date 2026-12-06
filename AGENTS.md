# foundry-performance-ledger agent guide

## Blockers the cloud cannot clear (owner, 6 December 2026)

Every cloud session, Claude or Codex, clears its own blockers. When one needs something only the owner's computer has (a login, a device or simulator, a local credential or tool, a VPN or internal host, a signed build), do not hand it back as an owner item: attach the owner's connected machine (`list_computer_folders`, then `request_computer_folder`) or start the work in a session on that machine, fix the blocker there, and land the change as usual. Only when no machine is online, or the step needs an owner decision (spend, price, a flag turned on, an irreversible or outward action), report it, naming the blocker and what the machine must serve.
