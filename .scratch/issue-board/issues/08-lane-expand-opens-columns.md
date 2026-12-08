# 08: Lane expand opens every column

**What to build:** Expanding a lane opens all of that lane's columns, including Done and Wontfix (which default to collapsed) and any column the user collapsed by hand — expanding clears the lane's per-column collapsed state. After expanding, collapsing an individual column in that lane still works as today. Collapsing the lane itself is unchanged. (Decision 13.)

**Blocked by:** None (can start immediately)

**Status:** done

- [ ] Expanding a collapsed lane shows every column in it with cards, including Done and Wontfix
- [ ] A column manually collapsed inside an expanded lane re-opens when the lane is collapsed and expanded again
- [ ] Per-column collapse within an expanded lane still works after the change
- [ ] Other lanes' column states are untouched by one lane's expand

## Comments

Completed by Sandcastle.
