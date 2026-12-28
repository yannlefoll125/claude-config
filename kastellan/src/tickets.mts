// The one ticket reader: the tracker CLI and the dashboard both parse ticket
// files through here, so the Status/Type/Blocked-by rules live in one place.

export const CLOSED_STATUSES = new Set(["done", "resolved", "wontfix"]);

export const stripBold = (s: string) => s.replace(/\*+/g, "").trim();

const field = (body: string, name: string): string | null => {
  const raw = body.match(new RegExp(`^\\**${name}:\\**\\s*(.+?)\\s*$`, "m"))?.[1];
  return raw ? stripBold(raw) : null;
};

/** Closed = Status is done, resolved or wontfix. No Status line stays open. */
export const isClosed = (status: string | null): boolean =>
  !!status && CLOSED_STATUSES.has(status.toLowerCase());

/** Held = open and Status is on the hold list (case-insensitive). No Status line is never held. */
export const isHeld = (status: string | null, hold: string[]): boolean =>
  !!status && !isClosed(status) && hold.some((h) => h.toLowerCase() === status.toLowerCase());

// "Blocked by: 02, 03 (note)" -> ["02","03"]; parenthetical notes are ignored.
export function blockerNums(body: string): string[] {
  const line = body.match(/^\**Blocked by:\**\s*(.+?)\s*$/im)?.[1] ?? "";
  return line.replace(/\([^)]*\)/g, "").match(/\b\d+\b/g) ?? [];
}

/** Every label on the `Labels:` line, file order, case preserved; [] when there is none. */
export function labelList(body: string): string[] {
  const raw = body.match(/^\**Labels:\**[ \t]*(.+?)[ \t]*$/m)?.[1] ?? "";
  return raw.split(",").map((s) => stripBold(s)).filter(Boolean);
}

/** Effective type: `Type:` lowercased, or `untyped` (the tracker.untyped config) when absent; "" = no type. */
export const effectiveType = (type: string | null, untyped: string): string | null =>
  type ? type.toLowerCase() : untyped || null;

export const hasLabel = (body: string, label: string) =>
  labelList(body).some((l) => l.toLowerCase() === label.toLowerCase());

export function parseTicket(body: string, fallbackTitle: string, untyped = "task") {
  const type = field(body, "Type");
  return {
    title: body.match(/^#\s+(.+)$/m)?.[1].trim() ?? fallbackTitle,
    status: field(body, "Status"),
    type: effectiveType(type, untyped),
    blockedBy: blockerNums(body),
    labels: labelList(body),
  };
}
