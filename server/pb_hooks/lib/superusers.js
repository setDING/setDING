/// <reference path="../../pb_data/types.d.ts" />

// Signing in as a superuser has one address, so that a rule for it in the
// proxy (Cloudflare Access, Caddy) covers it: PocketBase also takes the ID of
// a collection, another case of its name or an escaped one.

const PREFIX = "/api/collections/";
const NAME = "_superusers";

/// Middleware: answers 404 to a request to sign in as a superuser (every
/// action but the records, which need a superuser already) that does not name
/// the collection exactly `_superusers`.
function requirePlainPath(e) {
  const path = e.request.url.path || "";
  if (!path.startsWith(PREFIX)) return e.next();
  const [collection, action] = path.slice(PREFIX.length).split("/");
  if (!action || action === "records") return e.next();
  if (e.request.url.escapedPath().startsWith(`${PREFIX}${NAME}/`)) return e.next();
  let name = "";
  try {
    name = e.app.findCachedCollectionByNameOrId(collection).name;
  } catch (_) {
    return e.next(); // unknown: PocketBase answers
  }
  if (name !== NAME) return e.next();
  throw new NotFoundError();
}

module.exports = { requirePlainPath };
