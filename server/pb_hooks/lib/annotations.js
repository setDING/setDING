// Helpers for the freehand annotations (ADR-0032). PocketBase runs every hook
// handler in its own context, so handlers load this module with require().

/// At least the number of bytes [text] takes in the database: characters
/// beyond ASCII take up to three, and `<`, `>` and `&` are stored escaped.
function bytes(text) {
  const count = (pattern) => (text.match(pattern) || []).length;
  return text.length + count(/[\u0080-\uffff]/g) * 2 + count(/[<>&]/g) * 5;
}

/// Drops the oldest tombstones of [merged] while it is larger than the
/// field `data` of [collection] takes, but none of those just [sent] (#2061).
function fit(merged, sent, collection) {
  const max = collection.fields.getByName("data").maxSize;
  let over = bytes(JSON.stringify(merged)) - max;
  if (over <= 0) return;
  const tombstones = Object.keys(merged)
    .filter((id) => merged[id] && merged[id].deleted === true && !(id in sent))
    .sort((a, b) => Number(merged[a].t || 0) - Number(merged[b].t || 0));
  for (const id of tombstones) {
    if (over <= 0) return;
    over -= bytes(JSON.stringify({ [id]: merged[id] })) - 1;
    delete merged[id];
  }
}

module.exports = { fit };
