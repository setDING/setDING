// The items of a set (`setlists.items`, ADR-0015): a JSON list written by the
// apps. Fields this server does not know pass (ADR-0046).

const TEXTS = ["id", "type", "song", "sequence", "note", "icon", "details"];

/// Whether [item] is an object whose known fields have the right type; null
/// counts as left out.
function isItem(item) {
  if (item === null || typeof item !== "object" || Array.isArray(item)) return false;
  const missing = (v) => v === undefined || v === null;
  if (!TEXTS.every((f) => missing(item[f]) || typeof item[f] === "string")) return false;
  if (!missing(item.transpose) && typeof item.transpose !== "number") return false;
  const played = item.played;
  return missing(played) || (typeof played === "object" && !Array.isArray(played));
}

/// Refuses a request whose `items` are not a list of items; an empty value
/// is a set without items.
function validate(e) {
  let items;
  try {
    const raw = e.record.getString("items");
    items = raw === "" || raw === "null" ? [] : JSON.parse(raw);
  } catch (_) {
    items = null;
  }
  if (Array.isArray(items) && items.every(isItem)) return;
  const message = "The items of a set must be a list of set items.";
  throw new BadRequestError(message, {
    items: new ValidationError("invalid_items", message),
  });
}

module.exports = { validate };
