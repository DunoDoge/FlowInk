/**
 * 分层依赖检查：把架构约定变成可机械验证的规则。
 *
 * 编译期依赖只能指向更纯的层：entry → platform → data → domain。
 *   entry     可依赖 platform、data、domain 与系统 Kit
 *   platform  可依赖 data、domain 与系统 Kit
 *   data      可依赖 domain 与系统 Kit
 *   domain    不依赖任何其他模块，不得导入 ArkUI 与任何系统 Kit
 *
 * 用法：node tools/check-layers.mjs；有违规时以状态 1 退出并逐条列出。
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, dirname, relative, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const LAYERS = ['entry', 'platform', 'data', 'domain'];
/** 判定为“系统 Kit”的模块说明符前缀。 */
const KIT_PREFIXES = ['@kit.', '@ohos.', '@system.'];
const IMPORT_PATTERN = /(?:from\s+|import\s*\(\s*)['"]([^'"]+)['"]/g;

function listArkTsFiles(dir) {
  if (!statSync(dir, { throwIfNoEntry: false })?.isDirectory()) {
    return [];
  }
  const files = [];
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) {
      files.push(...listArkTsFiles(path));
    } else if (entry.name.endsWith('.ets')) {
      files.push(path);
    }
  }
  return files;
}

/** 返回说明符指向的工程内模块名；不是工程内模块时返回空串。 */
function resolveModule(specifier, file) {
  const byName = LAYERS.find((layer) => specifier === layer || specifier.startsWith(`${layer}/`));
  if (byName) {
    return byName;
  }
  if (specifier.startsWith('.')) {
    const target = relative(root, join(dirname(file), specifier));
    return LAYERS.find((layer) => target === layer || target.startsWith(`${layer}${sep}`)) ?? '';
  }
  return '';
}

function main() {
  const violations = [];
  for (const layer of LAYERS) {
    const allowedLayers = LAYERS.slice(LAYERS.indexOf(layer) + 1);
    const allowedKits = layer !== 'domain';
    for (const file of listArkTsFiles(join(root, layer, 'src', 'main', 'ets'))) {
      const text = readFileSync(file, 'utf8');
      for (const match of text.matchAll(IMPORT_PATTERN)) {
        const specifier = match[1];
        const target = resolveModule(specifier, file);
        // 模块内部的相对导入是同一层内的引用，不需要检查
        if (target === layer) {
          continue;
        }
        if (target && !allowedLayers.includes(target)) {
          violations.push(`${relative(root, file)} 导入了下层不能依赖的模块 ${target}（${specifier}）`);
        }
        if (!allowedKits && KIT_PREFIXES.some((prefix) => specifier.startsWith(prefix))) {
          violations.push(`${relative(root, file)} 导入了系统 Kit（${specifier}），领域层必须保持纯净`);
        }
      }
    }
  }
  for (const violation of violations) {
    console.error(violation);
  }
  console.log(violations.length === 0 ? '分层依赖检查通过' : `分层依赖检查发现 ${violations.length} 处违规`);
  process.exit(violations.length === 0 ? 0 : 1);
}

main();
