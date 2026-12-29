import { webview } from '@kit.ArkWeb';
import { util } from '@kit.ArkTS';
import { image } from '@kit.ImageKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { L10n, Lang } from '../common/L10n';

class ScanBridge {
  resultHandler: (value: string) => void = () => {};
  errorHandler: (message: string) => void = () => {};

  handleScanResult(value: string): void {
    this.resultHandler(value);
  }

  handleScanError(message: string): void {
    this.errorHandler(message);
  }
}

/**
 * 二维码扫描页：ArkWeb 加载本地 scan.html，使用摄像头预览 + jsQR 识别。
 * 支持直接从系统相册选择二维码图片，在 ArkTS 侧压缩为 JPEG data URL 后交给 jsQR 识别。
 * 识别成功后通过 JavaScriptProxy 回调结果并关闭。
 */
@Component
export struct QrScannerView {
  @Prop lang: Lang = 'zh';
  onResult: (value: string) => void = () => {};
  onCancel: () => void = () => {};
  @State busy: boolean = false;
  @State notice: string = '';
  private controller: webview.WebviewController = new webview.WebviewController();
  private bridge: ScanBridge = new ScanBridge();

  aboutToAppear(): void {
    this.bridge.resultHandler = (value: string): void => {
      this.onResult(value);
    };
    this.bridge.errorHandler = (message: string): void => {
      this.notice = message;
    };
  }

  aboutToDisappear(): void {
    try {
      this.controller.runJavaScript('window.shiyunStop && window.shiyunStop()').catch(() => {
        // 页面已销毁时忽略
      });
    } catch (err) {
      // 忽略
    }
  }

  private async pickFromGallery(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = '';
    try {
      const picker = new photoAccessHelper.PhotoViewPicker();
      const options = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const result = await picker.select(options);
      if (result.photoUris.length === 0) {
        this.busy = false;
        return;
      }
      this.notice = L10n.t('正在识别图片中的二维码…', 'Decoding QR code from image...');
      const dataUrl = await this.imageToDataUrl(result.photoUris[0]);
      const script = `window.shiyunDecodeImage && window.shiyunDecodeImage(${JSON.stringify(dataUrl)})`;
      await this.controller.runJavaScript(script);
      this.notice = '';
    } catch (err) {
      const error = err as Error;
      this.notice = L10n.t(`相册识别失败：${error.message}`, `Gallery scan failed: ${error.message}`);
    } finally {
      this.busy = false;
    }
  }

  private async imageToDataUrl(uri: string): Promise<string> {
    const source = image.createImageSource(uri);
    let pixelMap: image.PixelMap | undefined = undefined;
    let packer: image.ImagePacker | undefined = undefined;
    try {
      const info = await source.getImageInfo();
      let width = info.size.width;
      let height = info.size.height;
      const maxSide = 1280;
      if (width > maxSide || height > maxSide) {
        const scale = Math.min(maxSide / width, maxSide / height);
        width = Math.max(1, Math.round(width * scale));
        height = Math.max(1, Math.round(height * scale));
      }
      pixelMap = await source.createPixelMap({
        editable: false,
        desiredSize: { width: width, height: height }
      });
      packer = image.createImagePacker();
      const options: image.PackingOption = {
        format: 'image/jpeg',
        quality: 88
      };
      const buffer = await packer.packing(pixelMap, options);
      const bytes = new Uint8Array(buffer);
      const base64 = new util.Base64Helper().encodeToStringSync(bytes);
      return `data:image/jpeg;base64,${base64}`;
    } finally {
      if (packer !== undefined) {
        try {
          await packer.release();
        } catch (err) {
          // 忽略释放错误
        }
      }
      if (pixelMap !== undefined) {
        try {
          await pixelMap.release();
        } catch (err) {
          // 忽略释放错误
        }
      }
      try {
        await source.release();
      } catch (err) {
        // 忽略释放错误
      }
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Web({ src: $rawfile('scan.html'), controller: this.controller })
        .width('100%')
        .height('100%')
        .javaScriptAccess(true)
        .domStorageAccess(true)
        .mediaPlayGestureAccess(false)
        .onPermissionRequest((event) => {
          if (event) {
            event.request.grant(event.request.getAccessibleResource());
          }
        })
        .javaScriptProxy({
          object: this.bridge,
          name: 'shiyunScan',
          methodList: ['handleScanResult', 'handleScanError'],
          controller: this.controller
        })

      Row() {
        Button(L10n.t('关闭', 'Close'))
          .height(36)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick(() => {
            this.onCancel();
          })
        Blank()
        Button(this.busy ? L10n.t('识别中…', 'Decoding...') : L10n.t('从相册选择', 'Gallery'))
          .height(36)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .enabled(!this.busy)
          .onClick(() => {
            this.pickFromGallery();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12 })

      if (this.notice.length > 0) {
        Text(this.notice)
          .width('100%')
          .textAlign(TextAlign.Center)
          .fontSize(13)
          .fontColor(Color.White)
          .padding(10)
          .backgroundColor('#99000000')
          .borderRadius(10)
          .margin({ top: 56, left: 24, right: 24 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
  }
}
