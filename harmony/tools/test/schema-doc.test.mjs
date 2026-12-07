import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

/**
 * 检查表结构说明与 Schema.ets 是否一致：
 * 每张表、每一列都要在文档对应的小节里出现，文档里也不能出现 Schema 里没有的列。
 * 这样改了表结构却忘记更新文档时，持续集成会失败。
 */

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');

function schemaTables() {
  const source = readFileSync(join(root, 'data', 'src', 'main', 'ets', 'store', 'Schema.ets'), 'utf8');
  const tables = [];
  const namePattern = /export const (\w+_TABLE): string = '([^']+)';/g;
  let nameMatch = namePattern.exec(source);
  const tableNames = new Map();
  while (nameMatch !== null) {
    tableNames.set(nameMatch[2], nameMatch[1]);
    nameMatch = namePattern.exec(source);
  }
  // 每张表的列数组：const NOTES_COLUMNS: string[] = [ ... ];
  const columnPattern = /const (\w+)_COLUMNS: string\[\] = \[([\s\S]*?)\];/g;
  let columnMatch = columnPattern.exec(source);
  while (columnMatch !== null) {
    const tableName = columnMatch[1].toLowerCase();
    const columns = [];
    const quoted = /'([^']+)'/g;
    let quotedMatch = quoted.exec(columnMatch[2]);
    while (quotedMatch !== null) {
      columns.push(quotedMatch[1]);
      quotedMatch = quoted.exec(columnMatch[2]);
    }
    tables.push({ name: tableName, columns });
    columnMatch = columnPattern.exec(source);
  }
  assert.ok(tables.length >= 4, '至少解析出四张表');
  return tables;
}

function docSections() {
  const doc = readFileSync(join(root, 'docs', 'data-schema.md'), 'utf8');
  const sections = new Map();
  const headingPattern = /^## (.+)$/gm;
  const headings = [];
  let match = headingPattern.exec(doc);
  while (match !== null) {
    headings.push({ name: match[1].trim(), start: match.index });
    match = headingPattern.exec(doc);
  }
  for (let i = 0; i < headings.length; i++) {
    const end = i + 1 < headings.length ? headings[i + 1].start : doc.length;
    sections.set(headings[i].name, doc.substring(headings[i].start, end));
  }
  return sections;
}

test('表结构说明里有每张表', () => {
  const sections = docSections();
  for (const table of schemaTables()) {
    assert.ok(sections.has(table.name), `文档缺少小节：${table.name}`);
  }
});

test('每张表的列在文档里都有说明', () => {
  const sections = docSections();
  for (const table of schemaTables()) {
    const section = sections.get(table.name) ?? '';
    for (const column of table.columns) {
      assert.ok(section.includes('`' + column + '`'), `${table.name}.${column} 没有在文档里说明`);
    }
  }
});

test('文档里没有多余的列', () => {
  const sections = docSections();
  for (const table of schemaTables()) {
    const section = sections.get(table.name) ?? '';
    const documented = [];
    const rowPattern = /^\| `([^`]+)` \|/gm;
    let match = rowPattern.exec(section);
    while (match !== null) {
      documented.push(match[1]);
      match = rowPattern.exec(section);
    }
    for (const column of documented) {
      assert.ok(table.columns.includes(column), `文档里的 ${table.name}.${column} 不在 Schema.ets 中`);
    }
  }
});
