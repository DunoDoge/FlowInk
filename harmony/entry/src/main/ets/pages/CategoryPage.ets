import { common } from '@kit.AbilityKit';
import { initializeDatabase } from 'data';
import { Category } from 'domain';
import { logInfo } from 'platform';
import { CategoryEditor, CategoryEditorController } from '../components/CategoryEditor';
import { publishCreatedCategory } from '../model/CategoryPicker';

/**
 * 「新增分类」的薄宿主：笔记页「分类为」对话框点「新增分类」时路由到这里，
 * 只渲染仅创建模式的 `CategoryEditor`，保存后把新建分类交给笔记页并返回上一页。
 * 抽屉里的分类直接列出，长按在抽屉内打开同一个编辑器，不再经过本页（见 Index）。
 */
@Entry
@ComponentV2
struct CategoryPage {
  /** 数据库就绪前不渲染编辑器，避免保存时分类列表还没法读取。 */
  @Local ready: boolean = false;
  /** 编辑弹层的返回键入口：系统返回先关内层弹层，没有内层弹层才退回笔记页。 */
  private controller: CategoryEditorController = new CategoryEditorController();

  aboutToAppear(): void {
    this.load().catch(() => {
      logInfo('CategoryPage', '分类编辑器初始化失败');
    });
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(context);
    this.ready = true;
  }

  /** 系统返回：先关颜色/删除确认弹层；都没有时按取消处理，回到笔记页。 */
  onBackPress(): boolean {
    if (!this.controller.handleBack()) {
      this.getUIContext().getRouter().back();
    }
    return true;
  }

  build() {
    Stack() {
      if (this.ready) {
        CategoryEditor({
          createOnly: true,
          controller: this.controller,
          onSaved: (category: Category) => {
            // 从笔记页新建：把结果交给 EditPage，随后返回（任务 2.4）
            publishCreatedCategory(category.id);
            this.getUIContext().getRouter().back();
          },
          onCancel: () => {
            // 仅创建模式下取消等同于返回上一页，不写库
            this.getUIContext().getRouter().back();
          },
          onDeleted: () => {
            // 仅创建模式没有删除入口；防御性地按取消处理
            this.getUIContext().getRouter().back();
          },
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.materialGrey100'))
  }
}
