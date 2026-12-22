/**
 * 流墨自有文案、语言启用门槛与本地化状态检查。
 *
 * 自有集合是 base 资源里所有 flowink_* 键。base 提供英文，zh_CN 必须逐条完整。
 * 语言目录中 enabled 的语言必须提供全部自有译文（英文由 base 回退）；候选语言可以缺译，
 * 但不允许已经提供的自有译文出现空值、占位符不一致或旧上游品牌名。
 *
 * 用法：node tools/check-localization.mjs [--root <harmony 目录>] [--catalog <LocaleCatalog.ets>]
 *                                      [--report <报告路径>] [--check]
 *   --check  只校验，不写报告；报告与当前结果不一致时以非零状态退出
 */
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  checkTranslatedEntries,
  findDuplicateResourceNames,
  hasBrandLeak,
  isOwnedKey,
  parseLocaleCatalog,
} from './lib/localization.mjs';

function parseArgs(argv) {
  const scriptRoot = join(dirname(fileURLToPath(import.meta.url)), '..');
  const options = { root: scriptRoot, catalog: '', report: '', check: false };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--root' && argv[i + 1]) {
      options.root = resolve(argv[++i]);
    } else if (argv[i] === '--catalog' && argv[i + 1]) {
      options.catalog = resolve(argv[++i]);
    } else if (argv[i] === '--report' && argv[i + 1]) {
      options.report = resolve(argv[++i]);
    } else if (argv[i] === '--check') {
      options.check = true;
    } else {
      console.error(`未知参数：${argv[i]}`);
      process.exit(2);
    }
  }
  options.catalog = options.catalog || join(options.root, 'entry', 'src', 'main', 'ets', 'model', 'LocaleCatalog.ets');
  options.report = options.report || join(options.root, 'docs', 'flowink-localization-report.md');
  return options;
}

function readStringResource(path) {
  const raw = readFileSync(path, 'utf8');
  const doc = JSON.parse(raw);
  if (!Array.isArray(doc.string)) {
    throw new Error(`${path} 缺少 string 数组`);
  }
  return { raw, entries: doc.string };
}

function upstreamNames(root) {
  const path = join(root, '..', 'omniNotes', 'src', 'main', 'res', 'values', 'strings.xml');
  if (!existsSync(path)) {
    return [];
  }
  const xml = readFileSync(path, 'utf8');
  return [...xml.matchAll(/<string\s+name="([^"]+)"/g)].map((match) => match[1]);
}

function countPresent(names, map) {
  return names.filter((name) => map.has(name) && map.get(name) !== '').length;
}

function main() {
  const options = parseArgs(process.argv.slice(2));
  const resourcesDir = join(options.root, 'AppScope', 'resources');
  const errors = [];
  const base = readStringResource(join(resourcesDir, 'base', 'element', 'string.json'));

  for (const name of findDuplicateResourceNames(base.raw)) {
    errors.push(`[base] ${name}: JSON 中有重复名称`);
  }
  const baseMap = new Map(base.entries.map((entry) => [entry.name, entry.value]));
  const ownedNames = base.entries.filter((entry) => isOwnedKey(entry.name)).map((entry) => entry.name);
  const ownedBase = ownedNames.map((name) => ({ name, value: baseMap.get(name) }));
  const ownedByName = new Map(ownedBase.map((entry) => [entry.name, entry.value]));
  const upstream = upstreamNames(options.root);

  if (ownedNames.length === 0) {
    errors.push('[base] 没有找到 flowink_* 自有文案键');
  }
  for (const entry of ownedBase) {
    if (entry.value === '') {
      errors.push(`[base] ${entry.name}: 英文基准为空`);
    }
    if (hasBrandLeak(entry.name, entry.value)) {
      errors.push(`[base] ${entry.name}: 含旧上游品牌名`);
    }
  }

  const catalogSource = readFileSync(options.catalog, 'utf8');
  const catalog = parseLocaleCatalog(catalogSource);
  if (catalog.length === 0) {
    errors.push(`[${options.catalog}] 没有解析到 AppLocale 条目`);
  }
  const catalogByQualifier = new Map();
  const seenTags = new Set();
  for (const locale of catalog) {
    if (catalogByQualifier.has(locale.resourceQualifier)) {
      errors.push(`[语言目录] ${locale.resourceQualifier}: 限定词重复`);
    }
    if (seenTags.has(locale.languageTag)) {
      errors.push(`[语言目录] ${locale.languageTag}: 语言标签重复`);
    }
    seenTags.add(locale.languageTag);
    if (locale.direction !== 'ltr' && locale.direction !== 'rtl') {
      errors.push(`[语言目录] ${locale.resourceQualifier}: direction 只能是 ltr 或 rtl`);
    }
    catalogByQualifier.set(locale.resourceQualifier, locale);
  }

  const localeDirs = readdirSync(resourcesDir, { withFileTypes: true })
    .filter((entry) => entry.isDirectory() && entry.name !== 'base'
      && existsSync(join(resourcesDir, entry.name, 'element', 'string.json')))
    .map((entry) => entry.name)
    .sort();
  const sortedCatalog = [...catalogByQualifier.keys()].sort();
  for (const qualifier of sortedCatalog) {
    if (!localeDirs.includes(qualifier)) {
      errors.push(`[语言目录] ${qualifier}: 语言目录不存在或没有 string.json`);
    }
  }
  for (const qualifier of localeDirs) {
    if (!catalogByQualifier.has(qualifier)) {
      errors.push(`[语言目录] ${qualifier}: LocaleCatalog 中缺少此语言`);
    }
  }

  const enabledQualifiers = new Set(catalog.filter((locale) => locale.enabled).map((locale) => locale.resourceQualifier));
  for (const required of ['zh_CN', 'en_US']) {
    if (!enabledQualifiers.has(required)) {
      errors.push(`[语言目录] ${required}: 首版基线语言必须启用`);
    }
  }

  const localRows = [];
  const docs = new Map();
  for (const qualifier of localeDirs) {
    const doc = readStringResource(join(resourcesDir, qualifier, 'element', 'string.json'));
    docs.set(qualifier, doc);
    for (const name of findDuplicateResourceNames(doc.raw)) {
      errors.push(`[${qualifier}] ${name}: JSON 中有重复名称`);
    }
  }
  if (!docs.has('zh_CN')) {
    errors.push('[zh_CN] 缺少简体中文资源');
  }

  for (const qualifier of localeDirs) {
    const doc = docs.get(qualifier);
    const localeErrorsBefore = errors.length;
    checkTranslatedEntries(doc.entries, ownedByName, qualifier, errors);
    if (qualifier === 'zh_CN') {
      const values = new Map(doc.entries.map((entry) => [entry.name, entry.value]));
      for (const name of ownedNames) {
        if (!values.has(name)) {
          errors.push(`[zh_CN] ${name}: 缺少简体中文译文`);
        }
      }
    }
    const values = new Map(doc.entries.map((entry) => [entry.name, entry.value]));
    const ownPresent = qualifier === 'en_US' ? ownedNames.length : countPresent(ownedNames, values);
    const ownComplete = ownPresent === ownedNames.length;
    const catalogEntry = catalogByQualifier.get(qualifier);
    const enabled = catalogEntry !== undefined && catalogEntry.enabled;
    if (enabled && qualifier !== 'en_US' && !ownComplete) {
      const missing = ownedNames.filter((name) => !values.has(name) || values.get(name) === '');
      errors.push(`[${qualifier}] 已启用语言缺少 ${missing.length} 条自有文案：${missing.slice(0, 12).join(', ')}${missing.length > 12 ? '…' : ''}`);
    }
    localRows.push({
      qualifier,
      locale: catalogEntry,
      enabled,
      ownPresent,
      ownComplete,
      ownFromBase: qualifier === 'en_US',
      localeIssues: errors.slice(localeErrorsBefore).length > 0 || doc.entries.some((entry) => hasBrandLeak(entry.name, entry.value)),
      values,
    });
  }

  const rows = localRows.map((row) => {
    const ownText = row.ownFromBase ? `${ownedNames.length}/${ownedNames.length}（英文 base）` : `${row.ownPresent}/${ownedNames.length}`;
    const upstreamPresent = countPresent(upstream, row.values);
    const upstreamText = upstream.length === 0 ? '—' : `${upstreamPresent}/${upstream.length}`;
    const autoChecked = row.ownComplete && !row.localeIssues;
    const status = row.enabled ? '启用' : autoChecked ? '候选（自动检查通过，待走查）' : '候选';
    return `| ${row.qualifier} | ${row.locale?.languageTag ?? '—'} | ${ownText} | ${
      row.ownComplete ? '是' : '否'} | ${upstreamText} | ${row.localeIssues ? '有错误' : '通过'} | ${status} |`;
  });

  const enabledText = [...enabledQualifiers]
    .map((qualifier) => `${catalogByQualifier.get(qualifier)?.languageTag}（${qualifier}）`)
    .sort().join('、');
  const zhRow = localRows.find((row) => row.qualifier === 'zh_CN');
  const report = [
    '# 流墨自有文案与语言状态',
    '',
    '由 `tools/check-localization.mjs` 生成，请勿手工修改。运行 `node tools/check-localization.mjs` 重新生成。',
    '',
    '## 概况',
    '',
    `- 自有文案键（base 的 \`flowink_*\`）：${ownedNames.length} 条。`,
    `- 简体中文基线：${zhRow?.ownPresent ?? 0}/${ownedNames.length}。`,
    `- 已启用语言：${enabledText}。`,
    `- 自动检查问题：${errors.length} 条。`,
    '- 自有文案使用保留前缀、由 `tools/check-localization.mjs` 检查；上游迁移文案的完整度详见 [i18n-report.md](i18n-report.md)。',
    '- 候选语言可以缺自有译文但不得显示为已支持；启用与否以 `LocaleCatalog.ets` 的明确标记为准，自动检查只核验可自动判断的部分，界面走查仍需人工完成。',
    '',
    '## 语言状态',
    '',
    '| 限定词 | 语言标签 | 自有文案 | 自有完整 | 上游迁移译文（参考） | 自动检查 | 状态 |',
    '| --- | --- | --- | --- | --- | --- | --- |',
    ...rows,
    '',
    '## 问题明细',
    '',
  ];
  if (errors.length === 0) {
    report.push('- 无。');
  } else {
    for (const error of errors) {
      report.push(`- ${error}`);
    }
  }
  report.push('');
  const reportText = report.join('\n');

  for (const error of errors) {
    console.error(error);
  }
  if (options.check) {
    const current = existsSync(options.report) ? readFileSync(options.report, 'utf8').replace(/\r\n/g, '\n') : null;
    if (current !== reportText) {
      console.error(`本地化报告需要重新生成：${options.report}`);
    }
    const failed = errors.length > 0 || current !== reportText;
    console.log(failed ? `本地化检查未通过（问题 ${errors.length} 条）` : `本地化检查通过（${ownedNames.length} 条自有文案，${enabledQualifiers.size} 种已启用语言）`);
    process.exit(failed ? 1 : 0);
  }
  mkdirSync(dirname(options.report), { recursive: true });
  writeFileSync(options.report, reportText);
  console.log(errors.length === 0
    ? `本地化检查通过（${ownedNames.length} 条自有文案，${enabledQualifiers.size} 种已启用语言）`
    : `本地化检查失败：${errors.length} 条问题，详见 ${options.report}`);
  process.exit(errors.length === 0 ? 0 : 1);
}

main();
