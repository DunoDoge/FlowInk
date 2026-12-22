/** 关于页、导览与帮助入口的内容验收：检查当前代码不再引用旧品牌素材和上游链接。 */
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const entry = join(root, 'entry', 'src', 'main', 'ets');
const media = join(root, 'entry', 'src', 'main', 'resources', 'base', 'media');
const read = (path) => readFileSync(path, 'utf8');

test('关于页不再使用上游依赖清单、旧社区和旧图标', () => {
  const about = read(join(entry, 'pages', 'AboutPage.ets'));
  for (const forbidden of ['LIBRARIES', 'Acra', 'AppIntro', 'ChangelogLib', 'Crowdin', 'Telegram', 't.me/', 'tour_logo']) {
    assert.ok(!about.includes(forbidden), `关于页不应包含 ${forbidden}`);
  }
  assert.ok(about.includes('flowink_mark'), '关于页使用流墨自有标记');
  assert.ok(about.includes('officialProjectLinks'), '项目链接由集中配置筛选');
  assert.ok(about.includes('FLOWINK_UPSTREAM_URL'), '保留上游署名链接');
});

test('关于与许可的自有文案保留 GPL 署名且版权行与上游分开', () => {
  const strings = JSON.parse(read(join(root, 'AppScope', 'resources', 'base', 'element', 'string.json'))).string;
  const byName = new Map(strings.map((entry) => [entry.name, entry.value]));
  assert.match(byName.get('flowink_about_upstream_text'), /Omni-Notes/);
  assert.match(byName.get('flowink_about_upstream_license'), /GNU General Public License v3\.0/);
  assert.match(byName.get('flowink_about_copyright'), /FlowInk contributors/);
  assert.ok(!byName.has('flowink_copyright'), '旧的 Copyleft Feio 行不再存在');
  const chinese = JSON.parse(read(join(root, 'AppScope', 'resources', 'zh_CN', 'element', 'string.json'))).string;
  assert.match(chinese.find((entry) => entry.name === 'flowink_about_copyright').value, /流墨贡献者/);
});

test('流墨标记与四张导览插图存在，旧 Omni-Notes 图标素材已移除', () => {
  for (const name of ['flowink_mark.png', 'flowink_tour_capture.svg', 'flowink_tour_organize.svg',
    'flowink_tour_remind.svg', 'flowink_tour_keep.svg']) {
    assert.ok(existsSync(join(media, name)), `缺少 ${name}`);
  }
  for (const old of ['tour_logo.png', 'tour_slide2.png', 'tour_slide3.png', 'tour_slide4.png',
    'tour_slide5.png', 'tour_community.png']) {
    assert.ok(!existsSync(join(media, old)), `${old} 不应继续留在应用资源里`);
  }
});

test('设置页不显示测试版、不打开旧手册或上游测试链接', () => {
  const settings = read(join(entry, 'pages', 'SettingsPage.ets'));
  const groups = read(join(entry, 'model', 'SettingsGroups.ets'));
  for (const forbidden of ['beta_link', 'help_online_url', 'confirmTour', 'BETA_ITEMS', "item('', 'settings_beta'"]) {
    assert.ok(!settings.includes(forbidden), `SettingsPage 不应读取 ${forbidden}`);
    assert.ok(!groups.includes(forbidden), `SettingsGroups 不应包含 ${forbidden}`);
  }
  assert.ok(settings.includes('flowink_help_manual'), '帮助入口读取自有手册文案');
  assert.ok(groups.includes("'flowink_help_tour'"), '帮助入口读取自有导览文案');
});

test('导览与更新日志数据只引用流墨自有文案和配图', () => {
  const onboarding = read(join(entry, 'model', 'Onboarding.ets'));
  const releases = read(join(entry, 'model', 'ReleaseNotes.ets'));
  for (const forbidden of ['tour_listactivity_', 'tour_detailactivity_', 'tour_community', 'isDebugVersion']) {
    assert.ok(!onboarding.includes(forbidden), `Onboarding 不应包含 ${forbidden}`);
  }
  assert.ok(onboarding.includes("new TourPage('flowink_tour_welcome_title'"));
  assert.ok(onboarding.includes("'flowink_tour_keep_title'"));
  assert.ok(releases.includes("new ReleaseNote('0.1.0'"));
  assert.ok(releases.includes("'flowink_changelog_0_1_0_5'"));
});

test('署名、图标与本地化文档反映当前流墨状态，CI 已接入自有文案检查', () => {
  const notice = read(join(root, 'NOTICE.md'));
  const packagedNotice = read(join(root, 'entry', 'src', 'main', 'resources', 'rawfile', 'NOTICE.txt'));
  const appIcon = read(join(root, 'docs', 'app-icon.md'));
  assert.ok(!notice.includes('占位图'), 'NOTICE 不再称当前图标为占位图');
  assert.ok(!appIcon.includes('占位图'), '图标文档不再称当前图标为占位图');
  assert.ok(notice.includes('Copyright © 2026 FlowInk contributors'));
  assert.ok(notice.includes('GPL-3.0-or-later'));
  for (const fact of ['Omni-Notes Copyright (C) 2013-2026 Federico Iosue', 'prettytime', '3.2.7.Final',
    'FIPS PUB 46-3', '@ohos/hypium', '1.0.25', '@ohos/hamock', '1.0.0', 'Copyright © 2026 FlowInk contributors']) {
    assert.ok(notice.includes(fact), `NOTICE.md 保留事实：${fact}`);
  }
  for (const fact of ['Omni-Notes Copyright (C) 2013-2026 Federico Iosue', 'prettytime 3.2.7.Final',
    'FIPS PUB 46-3', '@ohos/hypium 1.0.25', '@ohos/hamock 1.0.0', 'Copyright © 2026 FlowInk contributors']) {
    assert.ok(packagedNotice.includes(fact), `应用内 NOTICE.txt 保留事实：${fact}`);
  }
  assert.ok(!packagedNotice.includes('|') && !packagedNotice.includes('](') && !packagedNotice.includes('`'),
    '应用内 NOTICE.txt 是可直接阅读的纯文本，不显示 Markdown 表格、链接或代码标记');
  assert.ok(appIcon.includes('flowink_mark.png'));
  const workflow = read(join(root, '..', '.github', 'workflows', 'harmony.yml'));
  assert.ok(workflow.includes('node tools/check-localization.mjs --check'), 'HarmonyOS CI 运行流墨文案检查');
  const pairing = read(join(root, 'docs', 'ui-parity.md'));
  assert.ok(pairing.includes('flowink-localized-identity-and-help'), 'UI 对齐文档记录范围已被新变更取代');
});

test('备份页不再展示当前版本不可用的旧平台入口', () => {
  const backup = read(join(entry, 'pages', 'BackupPage.ets'));
  assert.ok(!backup.includes('settings_import_from_springpad'), '不显示 Springpad 导入入口');
  assert.ok(!backup.includes('settings_change_backup_folder'), '不显示不会更改位置的备份文件夹入口');
  assert.ok(backup.includes('settings_backup'), '保留备份入口');
  assert.ok(backup.includes('settings_import'), '保留还原或删除备份入口');
  assert.ok(!backup.includes('data_import_message'), '还原动作不再使用含“长按删除”误导文案的上游键');
  assert.ok(backup.includes('flowink_backup_restore'), '还原动作使用流墨自有文案');
  const chinese = JSON.parse(read(join(root, 'AppScope', 'resources', 'zh_CN', 'element', 'string.json'))).string;
  const restore = chinese.find((entry) => entry.name === 'flowink_backup_restore');
  assert.equal(restore.value, '还原', '简体中文还原动作文案为单一动词');
});

test('设置开关的显示值集中在纯函数，覆盖全部开关键', () => {
  const settings = read(join(entry, 'pages', 'SettingsPage.ets'));
  const appSettings = read(join(entry, 'common', 'AppSettings.ets'));
  assert.ok(settings.includes('switchStateOf'), '设置页开关显示委托给纯函数');
  for (const key of ['SETTING_SWIPE_TO_TRASH', 'SETTING_INSTANT_SEARCH', 'SETTING_NOTIFICATION_VIBRATION',
    'SETTING_NOTIFICATION_SERVICE_LISTENER']) {
    assert.ok(appSettings.includes(key), `开关显示与写回覆盖 ${key}`);
  }
});

test('所有 @Entry 页面都登记在 main_pages.json，避免路由不可达', () => {
  const pagesDir = join(entry, 'pages');
  const registered = new Set(JSON.parse(read(join(root, 'entry', 'src', 'main', 'resources', 'base', 'profile',
    'main_pages.json'))).src);
  const entries = readdirSync(pagesDir).filter((name) => name.endsWith('.ets'))
    .filter((name) => /@Entry\b/.test(read(join(pagesDir, name))));
  for (const file of entries) {
    const route = `pages/${file.replace(/\.ets$/, '')}`;
    assert.ok(registered.has(route), `${route} 缺少 main_pages.json 登记`);
  }
  for (const route of ['pages/LanguagePage', 'pages/LicensePage']) {
    assert.ok(registered.has(route), `${route} 是设置与关于页可达性的新入口`);
  }
});
