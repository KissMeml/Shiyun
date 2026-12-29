import { curves } from '@kit.ArkUI';

const ICON_SIZE: number = 150;
const HALF: number = 75;

/**
 * 冷启动开屏动画：与 Android ShiyunSplash / iOS SplashView 对齐，
 * 把品牌图标按 2×2 分成 4 块，从四角旋转缩放滑入拼合，停留后淡出到主界面。
 */
@Component
export struct SplashOverlay {
  onFinished: () => void = () => {};
  @State assembled: boolean = false;
  @State showFull: boolean = false;
  @State fadeOut: boolean = false;
  private timers: number[] = [];

  aboutToAppear(): void {
    this.timers.push(setTimeout(() => {
      this.assembled = true;
    }, 60));
    this.timers.push(setTimeout(() => {
      this.showFull = true;
    }, 1480));
    this.timers.push(setTimeout(() => {
      this.fadeOut = true;
    }, 1940));
    this.timers.push(setTimeout(() => {
      this.onFinished();
    }, 2260));
  }

  aboutToDisappear(): void {
    for (const timer of this.timers) {
      clearTimeout(timer);
    }
    this.timers = [];
  }

  @Builder
  quadrant(row: number, col: number, delayMs: number, rotation: number) {
    Stack({ alignContent: Alignment.TopStart }) {
      Image($r('app.media.app_icon'))
        .width(ICON_SIZE)
        .height(ICON_SIZE)
        .objectFit(ImageFit.Contain)
        .offset({ x: -col * HALF, y: -row * HALF })
    }
    .width(HALF)
    .height(HALF)
    .clip(true)
    .position({ x: col * HALF, y: row * HALF })
    .translate({
      x: this.assembled ? 0 : (col === 0 ? -1 : 1) * 62,
      y: this.assembled ? 0 : (row === 0 ? -1 : 1) * 62
    })
    .rotate({ angle: this.assembled ? 0 : rotation })
    .scale({
      x: this.assembled ? 1 : 0.58,
      y: this.assembled ? 1 : 0.58
    })
    .animation({
      duration: 1000,
      delay: delayMs,
      curve: curves.cubicBezierCurve(0.35, 0.0, 0.20, 1.0)
    })
  }

  build() {
    Column() {
      Stack({ alignContent: Alignment.TopStart }) {
        this.quadrant(0, 0, 0, -28)
        this.quadrant(0, 1, 220, 28)
        this.quadrant(1, 0, 160, 24)
        this.quadrant(1, 1, 420, -24)
        Image($r('app.media.app_icon'))
          .width(ICON_SIZE)
          .height(ICON_SIZE)
          .objectFit(ImageFit.Contain)
          .opacity(this.showFull ? 1 : 0)
          .animation({ duration: 180, curve: Curve.EaseOut })
      }
      .width(ICON_SIZE)
      .height(ICON_SIZE)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('app.color.start_window_background'))
    .opacity(this.fadeOut ? 0 : 1)
    .animation({ duration: 300, curve: Curve.EaseOut })
    .hitTestBehavior(HitTestMode.Block)
  }
}
