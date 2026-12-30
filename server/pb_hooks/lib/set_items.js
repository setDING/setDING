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

/// Fields whose change is no change of the set's content.
const SYNC_FIELDS = ["id", "revision", "content_revision", "updated_by", "created", "updated"];

/// The items of [record] without the frozen plays (`played`, ADR-0046) and
/// without empty values, which apps send or leave out.
function itemsContent(record) {
  let items;
  try {
    items = JSON.parse(record.getString("items") || "[]") || [];
  } catch (_) {
    return record.getString("items");
  }
  if (!Array.isArray(items)) return record.getString("items");
  return JSON.stringify(
    items.map((item) =>
      isItem(item)
        ? Object.keys(item)
            .filter((k) => k !== "played" && item[k] !== null && item[k] !== "")
            .sort()
            .map((k) => [k, item[k]])
        : item,
    ),
  );
}

/// True if an update changes more of a set than the plays an app froze by
/// itself (#2136); the conflict check follows it (setlists.pb.js).
function contentChanged(record) {
  const original = record.original();
  const value = (r, field) => {
    const text = r.getString(field);
    return JSON.stringify([
      ["null", "[]", "{}"].includes(text) ? "" : text,
      // The text of a relation to several records is always empty.
      r.getStringSlice(field),
    ]);
  };
  return record.collection().fields.fieldNames().some((field) => {
    if (SYNC_FIELDS.includes(field)) return false;
    if (field === "items") return itemsContent(record) !== itemsContent(original);
    return value(record, field) !== value(original, field);
  });
}

module.exports = { validate, contentChanged };
