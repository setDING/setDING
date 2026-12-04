// The tip link (Ko-fi, ADR-0075, #1394) stays on the support page and the
// start page. The store apps open the other pages (docs_link.dart) and the
// stores do not allow an app to lead to outside payments (App Review
// guideline 3.1.1, Google Play's Payments policy), so neither the other
// pages nor the navigation, footer or header link to it. The floating
// button of the start page (SupportButton.astro) is the one component that
// does. Only the builds outside the stores open the support page itself
// (app/lib/support/support_link.dart).
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join, relative } from 'node:path';
import { test } from 'node:test';

const src = new URL('.', import.meta.url).pathname;
const docs = join(src, 'content/docs');
const startPages = ['index.mdx', 'en/index.mdx'];
const allowed = new Set([
  'support.mdx',
  'en/support.mdx',
  ...startPages,
  '../../components/SupportButton.astro',
]);

function files(dir: string): string[] {
  return readdirSync(dir, { withFileTypes: true }).flatMap((entry) =>
    entry.isDirectory()
      ? files(join(dir, entry.name))
      : [join(dir, entry.name)],
  );
}

test('the support page links to Ko-fi in both languages', () => {
  for (const page of ['support.mdx', 'en/support.mdx']) {
    assert.match(readFileSync(join(docs, page), 'utf8'), /ko-fi\.com\/setding/);
  }
});

test('only the support and start pages lead to the tip', () => {
  const sources = [
    ...files(docs),
    ...files(join(src, 'components')),
    new URL('../astro.config.mjs', import.meta.url).pathname,
  ];
  for (const file of sources) {
    const name = relative(docs, file);
    if (allowed.has(name)) continue;
    const text = readFileSync(file, 'utf8');
    assert.doesNotMatch(text, /ko-fi\.com/i, `${name} links to Ko-fi`);
    assert.doesNotMatch(text, /\/support\//, `${name} links to the support page`);
  }
});

test('only the start pages show the floating support button', () => {
  for (const file of files(docs)) {
    const name = relative(docs, file);
    const uses = /SupportButton/.test(readFileSync(file, 'utf8'));
    assert.equal(uses, startPages.includes(name), `${name}: SupportButton`);
  }
});

test('the floating support button loads nothing from Ko-fi', () => {
  const button = readFileSync(join(src, 'components/SupportButton.astro'), 'utf8');
  assert.doesNotMatch(button, /ko-fi\.com|<script/i);
  assert.match(button, /\/support\//);
});

test('the support page the app opens exists in both languages', () => {
  const app = readFileSync(
    new URL('../../app/lib/support/support_link.dart', import.meta.url),
    'utf8',
  );
  assert.match(app, /docsPageUrl\('support', locale\)/);
  for (const page of ['support.mdx', 'en/support.mdx']) {
    assert.ok(readFileSync(join(docs, page), 'utf8').length > 0, page);
  }
});
