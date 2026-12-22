/**
 * 流墨自己的版本更新日志。条目按版本从新到旧排列；标题与每条说明都使用
 * flowink_changelog_* 自有文案，不从 Android 的 changelog.xml 迁移。
 */
export class ReleaseNote {
  version: string = '';
  titleResource: string = '';
  bulletResources: string[] = [];

  constructor(version: string, titleResource: string, bulletResources: string[]) {
    this.version = version;
    this.titleResource = titleResource;
    this.bulletResources = bulletResources;
  }
}

export const RELEASE_NOTES: ReleaseNote[] = [
  new ReleaseNote('0.1.0', 'flowink_changelog_0_1_0_summary', [
    'flowink_changelog_0_1_0_1',
    'flowink_changelog_0_1_0_2',
    'flowink_changelog_0_1_0_3',
    'flowink_changelog_0_1_0_4',
    'flowink_changelog_0_1_0_5',
  ]),
];

/** 找到指定版本的条目；没有时返回 null。 */
export function releaseNoteForVersion(version: string): ReleaseNote | null {
  for (const note of RELEASE_NOTES) {
    if (note.version === version) {
      return note;
    }
  }
  return null;
}
