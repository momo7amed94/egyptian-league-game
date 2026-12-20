# Round resolver acceptance status

The private GitHub handoff was sent with the job disabled unless `RESOLVER_ENABLED=true`. Do not turn it on in the live project before checking the existing rules and the job's billing limit. The staging rules are deliberately not referenced by the deployment configuration. They do not include access needed for the rest of the app.

## What has been verified

- Plain Dart vector agrees with the app test, and two readers decode the same full server report.
- In a local Firebase Auth and Firestore emulator, with only the CLI endpoints redirected to loopback, the CLI authenticated as the bot, saw a due round, committed the fixture and its completion marker together, and declined to commit again. Two separate test identities read the same 4-1. Normal identities could not write a result; the bot could not write before kickoff, write an unstaged fixture, or delete a result. The local log is staged for handoff. This is not a scheduled GitHub run and used a synthetic fixture.
- The app's connected round clock no longer calls the local match engine or publishes outcomes. It only advances after reading the complete round and persists which official round was adopted. Demo mode still simulates locally.
- There is a separate pure cup settlement function with tests for reversed second-leg fixtures, extra time and penalties, prize allocation, and half sponsorship for both neutral finalists. It is not wired into the resolver or wallet persistence yet.

## Still required for the requested live proof

- Staging permission and credentials, plus a verified no-charge Actions cap.
- A trusted path that creates the immutable round manifest from real managers' stored choices. The current CLI consumes a staged JSON manifest and does not derive it from production user saves. An empty club, future fixtures and transitory missing inputs are not automatically administered.
- A server commit contract for cup progression, rewards and any changes to club balances. The staged results ledger is not a wallet ledger.
- A scheduled workflow log, then confirmation that two managers read the same result. A manual invocation or a demo APK cannot establish this.

## Cup day and transfer settlement (verified 19 Dec, emulators only)

- The resolver now settles a whole deciding cup day. It reads the official first leg, plays the second leg (or the single neutral final) from the saved elevens, and commits the match documents, the award receipt (`cup_settlements/{round}`) and the completion marker in one commit. A retry reports the round as already resolved and pays nothing again. The receipt carries the winner, the per-club awards, the champion and the next draw, and both managers read identical bytes.
- `--transfers` settles real purchases. A club's own manager writes `managers/{uid}` and `clubs/{clubId}` (balance and squad), lists a player in `listings/{playerId}`, and a buyer writes `purchase_intents/{playerId}`. The resolver validates both clubs and commits, in one commit: the transfer receipt (create-if-absent, so it can never run twice), the listing closed, the buyer debited, the seller credited the price minus the agent's cut, and the player moved between the two squads. A refusal writes `status: refused` with the reason (noFunds, notOwner, alreadySold, priceMismatch, buyerSquadFull, sellerSquadTooSmall, selfBuy).
- A listing expires after three rounds: the same run deletes unsold listings whose listed round is three or more rounds behind the staged round.
- Rules under `leagues/{season}/`: `clubs` (read by any signed-in manager, written by the resolver or that club's own manager), `managers` (the account's own link to its club), `listings` (only the owning club may list), `purchase_intents` (only the buyer, for himself), `transfers` (resolver only).

Caveat to settle before a live season: the resolver trusts the balance the app writes to its own club document, so the economy is not yet server-authoritative. That is acceptable while nothing is at stake, but it must move server-side before real managers compete.
