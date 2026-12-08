# 02: Open tabs self-reload via page hash

**What to build:** A board tab left open picks up merged page changes by
itself: within ~3 seconds of the page file changing on disk, the open tab
reloads and shows the new UI. The server includes a content hash of the page
file as one field in the existing board poll response (no new endpoint, no
push channel); the client remembers the first hash it sees and calls
`location.reload()` when a later poll returns a different one. The first poll
never reloads, a missing hash field never reloads, and data-only changes
(tickets, status, audit records) never change the hash.

**Blocked by:** None (can start immediately)

**Status:** done

- [ ] The board poll response carries a content hash of the page file; the
      rest of the API contract is unchanged (GET/HEAD only, 405 otherwise,
      no-store).
- [ ] Tests at the existing board HTTP seam (real server, ephemeral port,
      fixture tree) assert the hash field is present and that rewriting the
      page file on disk changes the hash on the next response.
- [ ] The page reloads itself on a hash change and never on first load or on
      data-only updates (client-side reload itself stays untested, consistent
      with the suite's treatment of the page's inline JS).

## Comments

Completed by Sandcastle.
