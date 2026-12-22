/**
 * 把安卓版的字符串资源迁移为鸿蒙资源，并产出缺失翻译清单。
 *
 * 规则见 lib/android-strings.mjs。生成结果直接入库，构建不依赖安卓目录；
 * 上游文案有更新时重新运行本脚本即可，手写的鸿蒙专有文案会被保留。
 * 本脚本只增删改自己生成的文件，不会删除整个目录；上游删除某种语言后，对应的限定词目录需要手工删除。
 *
 * 用法：node tools/migrate-strings.mjs [--android-res <安卓 res 目录>] [--check]
 *   --android-res  安卓的 res 目录，默认取仓库内的 omniNotes/src/main/res
 *   --check        只比对生成结果与仓库内文件是否一致，不写入；不一致时以状态 1 退出
 */
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  PICKER_LANGUAGE_CODES,
  PROGRAM_ARRAYS,
  FLOWINK_COPY_PREFIX,
  androidDirToQualifier,
  applyBrand,
  findFlowInkCopyCollisions,
  mergeEntries,
  parseStringArrays,
  parseStringElements,
  pickerCodeToQualifier,
} from './lib/android-strings.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const outputDir = join(root, 'AppScope', 'resources');
const reportPath = join(root, 'docs', 'i18n-report.md');
const LANGUAGE_DIR = /^values-[a-z]{2,3}-r[A-Z]{2}$/;
const DEFAULT_DIR = 'values';

/**
 * 繁体中文在上游缺少、但文案里含应用名的一条翻译：不补的话会回退到英文的 FlowInk。
 * 键是鸿蒙资源限定词；只在源语言里不存在同名条目时补入，上游以后补上翻译时自动让位。
 */
const MANUAL_TRANSLATIONS = {
  zh_TW: [
    { name: 'settings_import_legacy_summary', value: '允許還原使用流墨第 6 版之前版本建立的舊備份' },
  ],
};

function parseArgs(argv) {
  const options = { androidRes: resolve(root, '..', 'omniNotes', 'src', 'main', 'res'), check: false };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--android-res' && argv[i + 1]) {
      options.androidRes = resolve(argv[i + 1]);
      i++;
    } else if (argv[i] === '--check') {
      options.check = true;
    } else {
      console.error(`未知参数：${argv[i]}`);
      process.exit(2);
    }
  }
  return options;
}

function readAndroid(res, dir, file) {
  const path = join(res, dir, file);
  return existsSync(path) ? readFileSync(path, 'utf8') : '';
}

/**
 * 解析一个资源目录。空字符串的条目不参与翻译，单独返回其名称；
 * allStringNames 与 allArrayNames 是源文件里出现过的全部名称，用来判定条目的归属。
 */
function readSourceDir(res, dir) {
  const strings = parseStringElements(readAndroid(res, dir, 'strings.xml'));
  const allArrays = parseStringArrays(readAndroid(res, dir, 'arrays.xml'));
  return {
    strings: strings.filter((entry) => entry.value !== ''),
    emptyNames: strings.filter((entry) => entry.value === '').map((entry) => entry.name),
    allStringNames: strings.map((entry) => entry.name),
    arrays: allArrays.filter((array) => !PROGRAM_ARRAYS.includes(array.name)),
    allArrayNames: allArrays.map((array) => array.name),
  };
}

function readExisting(path) {
  if (!existsSync(path)) {
    return [];
  }
  return Object.values(JSON.parse(readFileSync(path, 'utf8')))[0] ?? [];
}

function percent(part, whole) {
  return whole === 0 ? '0%' : `${Math.round((part / whole) * 100)}%`;
}

function codeList(names) {
  return names.map((name) => `\`${name}\``).join(', ');
}

function brandEntries(entries, qualifier) {
  return entries.map((entry) => {
    const result = applyBrand(entry.value, qualifier);
    return { name: entry.name, value: result.text, replaced: result.replaced };
  });
}

function brandValues(values, qualifier) {
  return values.map((value) => applyBrand(value, qualifier).text);
}

/** 鸿蒙的字符串数组要求每一项是 { value } 对象。 */
function toArrayResource(array, qualifier) {
  return { name: array.name, value: brandValues(array.values, qualifier).map((value) => ({ value })) };
}

function withoutFlag(entries) {
  return entries.map(({ replaced, ...entry }) => entry);
}

function main() {
  const options = parseArgs(process.argv.slice(2));
  const res = options.androidRes;
  if (!existsSync(join(res, DEFAULT_DIR, 'strings.xml'))) {
    console.error(`找不到安卓字符串资源：${res}`);
    process.exit(2);
  }

  const base = readSourceDir(res, DEFAULT_DIR);
  const baseNames = base.strings.map((entry) => entry.name);
  const brandedBase = brandEntries(base.strings, 'base');
  const baseValues = new Map(brandedBase.map((entry) => [entry.name, entry.value]));
  const baseArrayLengths = new Map(base.arrays.map((array) => [array.name, array.values.length]));
  const pickerQualifiers = new Map(PICKER_LANGUAGE_CODES.map((code) => [pickerCodeToQualifier(code), code]));
  const reservedCollisions = new Set([
    ...findFlowInkCopyCollisions([...base.allStringNames, ...base.allArrayNames]),
  ]);

  /** 待写入的文件：限定词目录、资源类型、条目，以及归属转换器的名称。合并手写条目在落盘前进行。 */
  const files = [];
  const planDir = (source, qualifier, type, entries) => {
    const ownedNames = type === 'string' ? source.allStringNames : source.allArrayNames;
    files.push({ qualifier, type, ownedNames, path: join(outputDir, qualifier, 'element', `${type}.json`), entries });
  };

  planDir(base, 'base', 'string', withoutFlag(brandedBase));
  planDir(base, 'base', 'strarray', base.arrays.map((array) => toArrayResource(array, 'base')));

  const rows = [];
  const missingLists = [];
  const notes = [];
  const brandReplacements = brandedBase.filter((entry) => entry.replaced).map((entry) => `base/${entry.name}`);

  for (const dir of readdirSync(res).filter((name) => LANGUAGE_DIR.test(name)).sort()) {
    const language = readSourceDir(res, dir);
    for (const name of findFlowInkCopyCollisions([...language.allStringNames, ...language.allArrayNames])) {
      reservedCollisions.add(name);
    }
    const qualifier = androidDirToQualifier(dir);
    const pickerCode = pickerQualifiers.get(qualifier) ?? '';
    if (language.strings.length === 0 && language.arrays.length === 0) {
      rows.push({ dir, qualifier, pickerCode, emptyDir: true });
      continue;
    }

    const branded = brandEntries(language.strings, qualifier);
    const sourceNames = new Set(language.strings.map((entry) => entry.name));
    const manual = (MANUAL_TRANSLATIONS[qualifier] ?? [])
      .filter((entry) => !sourceNames.has(entry.name))
      .map((entry) => {
        const result = applyBrand(entry.value, qualifier);
        return { name: entry.name, value: result.text, replaced: result.replaced };
      });
    const translated = [...branded.filter((entry) => baseValues.has(entry.name)), ...manual];
    const orphans = branded.filter((entry) => !baseValues.has(entry.name)).map((entry) => entry.name);
    const translatedNames = new Set(translated.map((entry) => entry.name));
    const missing = baseNames.filter((name) => !translatedNames.has(name));
    const emptySkipped = language.emptyNames.filter((name) => baseValues.has(name));
    const sameAsDefault = translated.filter((entry) => entry.value === baseValues.get(entry.name)).length;

    const arrays = language.arrays.filter((array) => baseArrayLengths.get(array.name) === array.values.length);
    const mismatchedArrays = language.arrays
      .filter((array) => baseArrayLengths.has(array.name) && baseArrayLengths.get(array.name) !== array.values.length)
      .map((array) => array.name);
    const unknownArrays = language.arrays.filter((array) => !baseArrayLengths.has(array.name)).map((array) => array.name);

    planDir(language, qualifier, 'string', withoutFlag(translated));
    if (arrays.length > 0) {
      planDir(language, qualifier, 'strarray', arrays.map((array) => toArrayResource(array, qualifier)));
    }
    brandReplacements.push(...translated.filter((entry) => entry.replaced).map((entry) => `${qualifier}/${entry.name}`));

    rows.push({
      dir,
      qualifier,
      pickerCode,
      emptyDir: false,
      translated: translated.length,
      missing: missing.length,
      sameAsDefault,
      emptySkipped: emptySkipped.length,
      arrays: arrays.length,
    });
    if (missing.length > 0) {
      missingLists.push({ qualifier, missing });
    }
    if (orphans.length > 0) {
      notes.push(`${dir} 中有 ${orphans.length} 条文案在默认语言里已不存在，未迁移：${codeList(orphans)}`);
    }
    if (mismatchedArrays.length > 0) {
      notes.push(`${dir} 中数组 ${codeList(mismatchedArrays)} 的条目数与默认语言不一致，未迁移`);
    }
    if (unknownArrays.length > 0) {
      notes.push(`${dir} 中数组 ${codeList(unknownArrays)} 在默认语言里不存在，未迁移`);
    }
  }

  if (reservedCollisions.size > 0) {
    console.error(`上游源出现流墨自有文案保留前缀 ${FLOWINK_COPY_PREFIX} 的键，迁移已停止：${[...reservedCollisions].sort().join(', ')}`);
    process.exit(2);
  }

  const languageRows = rows.filter((row) => !row.emptyDir);
  const totalMissing = languageRows.reduce((sum, row) => sum + row.missing, 0);
  const qualifiedDirs = new Set(files.map((file) => file.qualifier));

  const lines = [
    '# 字符串迁移清单',
    '',
    '由 `tools/migrate-strings.mjs` 生成，请勿手工修改。运行 `node tools/migrate-strings.mjs` 重新生成。',
    '',
    '## 概况',
    '',
    `- 安卓侧有 ${rows.length} 个语言目录，其中 ${rows.length - languageRows.length} 个为空目录；语言选择器提供 ${PICKER_LANGUAGE_CODES.length} 种语言。`,
    `- 默认语言（英文）有 ${base.strings.length} 条字符串、${base.arrays.length} 个文案数组。`,
    `- 鸿蒙侧生成 ${qualifiedDirs.size} 个限定词目录（含 base），共 ${files.length} 个资源文件。`,
    `- 各语言缺失翻译合计 ${totalMissing} 条，明细见下文。`,
    `- 界面文案中的上游品牌名已替换为本应用名称，共 ${brandReplacements.length} 处；上游署名在关于页另行表述。`,
    `- 只供程序取值的数组不进资源（${codeList(PROGRAM_ARRAYS)}），在代码里用常量表达。`,
    `- 默认语言中的空字符串未迁移：${codeList(base.emptyNames)}。`,
    '',
    '## 各语言翻译完整度',
    '',
    '| 安卓目录 | 鸿蒙限定词 | 选择器 | 已翻译 | 缺失 | 完整度 | 与英文相同 | 空值跳过 | 文案数组 |',
    '|---|---|---|---|---|---|---|---|---|',
  ];
  for (const row of rows) {
    if (row.emptyDir) {
      lines.push(`| ${row.dir} | ${row.qualifier} | ${row.pickerCode} | 0 | ${base.strings.length} | 0% | 0 | 0 | 0 |`);
      continue;
    }
    lines.push(
      `| ${row.dir} | ${row.qualifier} | ${row.pickerCode} | ${row.translated} | ${row.missing} | ${percent(row.translated, base.strings.length)} | ${row.sameAsDefault} | ${row.emptySkipped} | ${row.arrays} |`,
    );
  }
  lines.push(
    '',
    '“选择器”一列为空表示该语言不在安卓版的语言选择器中，只随系统语言生效。“与英文相同”统计与英文原文完全一致的条目，多半是尚未翻译的占位。',
    '',
  );
  if (missingLists.length > 0) {
    lines.push('## 缺失翻译清单', '');
    for (const { qualifier, missing } of missingLists) {
      lines.push(`### ${qualifier}（${missing.length} 条）`, '', codeList(missing), '');
    }
  }
  if (brandReplacements.length > 0) {
    lines.push('## 品牌名替换的位置', '', codeList(brandReplacements), '');
  }
  if (notes.length > 0) {
    lines.push('## 需要留意的情况', '', ...notes.map((note) => `- ${note}`), '');
  }

  /** 与仓库内文件逐个比对；非 --check 模式下把不一致的写入。 */
  const outputs = [
    ...files.map((file) => ({
      path: file.path,
      content: `${JSON.stringify({ [file.type]: mergeEntries(file.entries, readExisting(file.path), new Set(file.ownedNames)) }, null, 2)}\n`,
    })),
    { path: reportPath, content: lines.join('\n') },
  ];
  let outdated = 0;
  for (const output of outputs) {
    const current = existsSync(output.path) ? readFileSync(output.path, 'utf8').replace(/\r\n/g, '\n') : null;
    if (current === output.content) {
      continue;
    }
    outdated++;
    if (options.check) {
      console.error(`与生成结果不一致：${output.path}`);
      continue;
    }
    mkdirSync(dirname(output.path), { recursive: true });
    writeFileSync(output.path, output.content);
  }

  if (options.check) {
    console.log(outdated === 0 ? `字符串迁移结果与仓库一致（${outputs.length} 个文件）` : `有 ${outdated} 个文件与生成结果不一致`);
    process.exit(outdated === 0 ? 0 : 1);
  }
  console.log(`已生成 ${files.length} 个资源文件与缺失翻译清单：${reportPath}`);
  console.log(`鸿蒙侧 ${qualifiedDirs.size} 个限定词目录，各语言缺失翻译合计 ${totalMissing} 条`);
}

main();
