/**
 * GitHub Actions 路径过滤的离线判定，只覆盖本仓库工作流用到的写法。
 *
 * 按 GitHub 文档描述的语义模拟“改了哪些文件会触发哪个工作流”，用来在不推送的情况下核对
 * 路径过滤是否达到预期，并在有人改动过滤规则时提供回归保护。真实触发结果仍以推送后的运行为准。
 * 只解析 on 块里的 paths 与 paths-ignore，不涉及分支、标签与 schedule 过滤。
 */

const UNSUPPORTED = /[?\[\]{}!\\]/;

/** 去掉 yaml 字符量两侧的引号。 */
function unquote(text) {
  const value = text.trim();
  return value.length >= 2 && (value[0] === "'" || value[0] === '"') && value.at(-1) === value[0]
    ? value.slice(1, -1)
    : value;
}

/**
 * 解析 on 块，还原其中的嵌套映射与列表。只认识本仓库用到的两种写法：
 * 列表形式 `on: [push, pull_request]`，以及每个事件下带 paths、paths-ignore 等键的块形式。
 */
export function parseOnBlock(yaml) {
  const lines = yaml.replace(/\r\n/g, '\n').split('\n');
  const start = lines.findIndex((line) => /^on:/.test(line));
  if (start < 0) {
    return {};
  }
  const inline = /^on:\s*\[(.*)\]/.exec(lines[start]);
  if (inline) {
    return Object.fromEntries(inline[1].split(',').map((event) => [event.trim(), {}]));
  }

  const block = [];
  for (let i = start + 1; i < lines.length; i++) {
    const text = lines[i].trim();
    if (text === '' || text.startsWith('#')) {
      continue;
    }
    if (!lines[i].startsWith(' ')) {
      break;
    }
    block.push(lines[i]);
  }

  const root = {};
  const stack = [{ indent: 0, container: root }];
  for (let index = 0; index < block.length; index++) {
    const line = block[index];
    const indent = line.length - line.trimStart().length;
    while (stack.length > 1 && indent <= stack[stack.length - 1].indent) {
      stack.pop();
    }
    const parent = stack[stack.length - 1].container;
    const text = line.trim();
    if (text.startsWith('- ')) {
      parent.push(unquote(text.slice(2)));
      continue;
    }
    const separator = text.indexOf(':');
    const key = text.slice(0, separator);
    const value = text.slice(separator + 1).trim();
    if (value !== '') {
      parent[key] = unquote(value);
    } else {
      const next = block[index + 1]?.trimStart() ?? '';
      const container = next.startsWith('- ') ? [] : {};
      parent[key] = container;
      stack.push({ indent, container });
    }
  }
  return root;
}

/** 把工作流里用到的通配符写法转成正则：`**` 匹配任意多级目录，`*` 匹配一级之内的任意字符。 */
export function patternToRegExp(pattern) {
  if (UNSUPPORTED.test(pattern)) {
    throw new Error(`路径过滤用了这里未支持的通配符写法：${pattern}`);
  }
  let source = '^';
  for (const segment of pattern.split('/')) {
    if (segment === '**') {
      source += '(?:/.*)?';
      continue;
    }
    const literal = segment.replace(/[.+^$()|]/g, '\\$&').replace(/\*/g, '[^/]*');
    source += source === '^' ? literal : `/${literal}`;
  }
  return new RegExp(`${source}$`);
}

function matchesAny(file, patterns) {
  return patterns.some((pattern) => patternToRegExp(pattern).test(file));
}

function listOf(value) {
  return Array.isArray(value) ? value : [];
}

/**
 * 判断一个工作流是否会被给定的事件与改动文件触发。
 * 事件不在触发条件里时返回 false；事件没有路径过滤时总是触发。
 */
export function isTriggeredBy(workflowYaml, event, changedFiles) {
  const filters = parseOnBlock(workflowYaml)[event];
  if (filters === undefined) {
    return false;
  }
  const paths = listOf(filters.paths);
  const pathsIgnore = listOf(filters['paths-ignore']);
  if (paths.length === 0 && pathsIgnore.length === 0) {
    return true;
  }
  if (paths.length > 0 && !changedFiles.some((file) => matchesAny(file, paths))) {
    return false;
  }
  if (pathsIgnore.length > 0 && changedFiles.every((file) => matchesAny(file, pathsIgnore))) {
    return false;
  }
  return true;
}
