/**
 * 原生解析核的后台线程调度。
 *
 * libshiyun_napi.so 的调用是同步阻塞的（内部走 Go 网络请求），在 UI 线程直接调用会
 * 触发 APP_FREEZE（THREAD_BLOCK_6S）。这里统一通过 taskpool 派发到工作线程执行，
 * 调用方仍然拿到 Promise，UI 线程不再被网络等待卡住。
 */
import { taskpool } from '@kit.ArkTS';
import {
  createFolder as nativeCreateFolder,
  createShareLink as nativeCreateShareLink,
  deleteDriveItems as nativeDeleteDriveItems,
  fetchQuota as nativeFetchQuota,
  listDriveDir as nativeListDriveDir,
  listShareDir as nativeListShareDir,
  loginWithPassword as nativeLoginWithPassword,
  loginWithSms as nativeLoginWithSms,
  loginXunleiPassword as nativeLoginXunleiPassword,
  moveDriveItems as nativeMoveDriveItems,
  renameDriveItem as nativeRenameDriveItem,
  resolve as nativeResolve,
  resolveDownloadLink as nativeResolveDownloadLink,
  saveShareToDrive as nativeSaveShareToDrive,
  sendSmsCode as nativeSendSmsCode,
  uploadLocalFile as nativeUploadLocalFile,
  verifyLoginCookie as nativeVerifyLoginCookie
} from 'libshiyun_napi.so';

/** 工作线程入口：按操作名分发到对应原生函数，入参与返回值均为 JSON 字符串。 */
@Concurrent
function runNativeOp(op: string, args: string[]): string {
  switch (op) {
    case 'resolve':
      return nativeResolve(args[0], args[1], args[2]);
    case 'listShareDir':
      return nativeListShareDir(args[0], args[1]);
    case 'resolveDownloadLink':
      return nativeResolveDownloadLink(args[0], args[1]);
    case 'verifyLoginCookie':
      return nativeVerifyLoginCookie(args[0], args[1]);
    case 'listDriveDir':
      return nativeListDriveDir(args[0], args[1], args[2], args[3]);
    case 'loginWithPassword':
      return nativeLoginWithPassword(args[0], args[1], args[2]);
    case 'loginXunleiPassword':
      return nativeLoginXunleiPassword(args[0], args[1]);
    case 'sendSmsCode':
      return nativeSendSmsCode(args[0], args[1]);
    case 'loginWithSms':
      return nativeLoginWithSms(args[0], args[1]);
    case 'saveShareToDrive':
      return nativeSaveShareToDrive(args[0], args[1], args[2], args[3]);
    case 'fetchQuota':
      return nativeFetchQuota(args[0], args[1]);
    case 'deleteDriveItems':
      return nativeDeleteDriveItems(args[0], args[1], args[2]);
    case 'renameDriveItem':
      return nativeRenameDriveItem(args[0], args[1], args[2], args[3]);
    case 'createFolder':
      return nativeCreateFolder(args[0], args[1], args[2], args[3]);
    case 'createShareLink':
      return nativeCreateShareLink(args[0], args[1], args[2], args[3], args[4]);
    case 'moveDriveItems':
      return nativeMoveDriveItems(args[0], args[1], args[2], args[3]);
    case 'uploadLocalFile':
      return nativeUploadLocalFile(args[0], args[1], args[2], args[3]);
    default:
      throw new Error(`unknown native op: ${op}`);
  }
}

/** 在 taskpool 工作线程执行一次原生核调用。 */
export async function callNative(op: string, args: string[]): Promise<string> {
  const result = await taskpool.execute(runNativeOp, op, args);
  return result as string;
}
