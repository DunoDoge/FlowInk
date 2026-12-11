/**
 * 分类选择与新建的跨页面约定。
 *
 * 安卓用 Activity 的 `onActivityResult` 把新建的分类带回笔记页；鸿蒙的路由 `back()`
 * 没有返回值，因此沿用 `Index` 与 `CategoryPage` 之间 `flowink.pendingCategory` 的做法，
 * 用 `AppStorage` 传递新建分类的标识。写入与取走都收在这里，读取方取走后立即删除。
 */
const PENDING_CREATED_CATEGORY = 'flowink.pendingCreatedCategory';

/** 发布新建分类的标识；无效标识（空或非正数）不写入，避免读取方误消费。 */
export function publishCreatedCategory(id: number | null): void {
  if (id === null || id <= 0) {
    return;
  }
  AppStorage.setOrCreate<number>(PENDING_CREATED_CATEGORY, id);
}

/** 取走新建分类的标识；取走后立即删除，避免返回列表页时被误消费。 */
export function takeCreatedCategoryId(): number | null {
  const id = AppStorage.get<number>(PENDING_CREATED_CATEGORY);
  AppStorage.delete(PENDING_CREATED_CATEGORY);
  if (id === undefined || id === null || id <= 0) {
    return null;
  }
  return id;
}
