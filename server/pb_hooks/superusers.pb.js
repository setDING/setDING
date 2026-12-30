/// <reference path="../pb_data/types.d.ts" />

// The one address to sign in as a superuser; the logic is in
// lib/superusers.js.
routerUse((e) => require(`${__hooks}/lib/superusers.js`).requirePlainPath(e));
