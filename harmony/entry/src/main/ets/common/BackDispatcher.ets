/**
 * 系统返回键分发。
 *
 * ArkUI 只有 @Entry 组件能收到 onBackPress，预览视图等子组件无法直接拦截。
 * 子组件在显示期间向这里注册处理器，Index 的 onBackPress 与 NavDestination.onBackPressed
 * 先询问分发器；处理器按后注册先执行的顺序调用，返回 true 表示已消费，不再走默认返回（退出应用或弹栈）。
 */
export type BackListener = () => boolean;

class BackDispatcher {
  private listeners: BackListener[] = [];

  register(listener: BackListener): void {
    this.unregister(listener);
    this.listeners.push(listener);
  }

  unregister(listener: BackListener): void {
    const index = this.listeners.indexOf(listener);
    if (index >= 0) {
      this.listeners.splice(index, 1);
    }
  }

  dispatch(): boolean {
    for (let i = this.listeners.length - 1; i >= 0; i--) {
      try {
        if (this.listeners[i]()) {
          return true;
        }
      } catch (err) {
        // 单个处理器异常不影响其他处理器
      }
    }
    return false;
  }
}

export const backDispatcher: BackDispatcher = new BackDispatcher();
