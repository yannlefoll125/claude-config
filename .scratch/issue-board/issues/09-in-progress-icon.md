# 09: In-progress icon on cards

**What to build:** A card shows an in-progress glyph when work is happening on it, without leaving its triage column and without any new `Status:` value. Two signals drive it: a running Sandcastle agent whose ticket path matches the card's id (the Sandcastle status feed is already polled by the page), or the ticket's status being `claimed`. The same glyph renders in two states: animated/pulsing while an agent is actually running, static when the ticket is merely claimed. When neither signal holds, the card looks as it does today. (Decisions 14–16.)

**Blocked by:** None (can start immediately)

**Status:** done

- [ ] A card whose id matches a running Sandcastle agent's ticket shows the pulsing glyph while the agent runs, and loses it when the agent finishes or fails
- [ ] A card with status `claimed` shows the static glyph
- [ ] Both signals at once render as the pulsing (live) state
- [ ] Cards stay in their existing columns; no new column or status value is introduced
- [ ] The board renders normally when the Sandcastle status feed is absent (no session yet)

## Comments

Completed by Sandcastle.
