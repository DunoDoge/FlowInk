import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, mkdtempSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { writeFallbackPages } from './locale-fallback.mjs';

test('缺译主题生成明确的英文回退页，完整页面不被覆盖', () => {
  const root = mkdtempSync(join(tmpdir(), 'flowink-manual-fallback-'));
  try {
    mkdirSync(join(root, 'en'), { recursive: true });
    writeFileSync(join(root, 'en', 'index.html'), 'english home');
    writeFileSync(join(root, 'en', 'notes.html'), 'english notes');
    writeFileSync(join(root, 'en', 'getting-started.html'), 'english start');
    mkdirSync(join(root, 'de'), { recursive: true });
    writeFileSync(join(root, 'de', 'notes.html'), 'deutsche notizen');

    const written = writeFallbackPages(root, {
      defaultLocale: 'en',
      locales: [{ code: 'en', label: 'English' }, { code: 'de', label: 'Deutsch' }],
      topics: ['index', 'notes', 'getting-started'],
    });

    assert.equal(written.length, 2);
    assert.equal(readFileSync(join(root, 'de', 'notes.html'), 'utf8'), 'deutsche notizen');
    const fallback = readFileSync(join(root, 'de', 'getting-started.html'), 'utf8');
    assert.match(fallback, /<iframe src="\/FlowInk\/manual\/en\/getting-started\.html"/);
    assert.match(fallback, /English version is shown below/);
    assert.match(fallback, /Deutsch/);
    assert.match(fallback, /hreflang="en"/);
    assert.match(fallback, /aria-label="Manual languages"/);
    assert.doesNotMatch(fallback, /http-equiv="refresh"/);
    assert.equal(existsSync(join(root, 'en', 'getting-started.html')), true);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
