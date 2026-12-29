import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';

/**
 * 基于 HarmonyOS Asset Store Kit 的系统级加密存储。
 * 账号 Cookie/Token 以 SECRET 形式保存在系统资产库中，由系统密钥库加密，不再明文写入 preferences。
 */
export class SecretStore {
  private static toBytes(text: string): Uint8Array {
    return new util.TextEncoder().encodeInto(text);
  }

  private static fromBytes(bytes: Uint8Array): string {
    return util.TextDecoder.create('utf-8').decodeToString(bytes);
  }

  private static aliasMap(alias: string): asset.AssetMap {
    const map: asset.AssetMap = new Map();
    map.set(asset.Tag.ALIAS, SecretStore.toBytes(alias));
    return map;
  }

  /** 账号凭证别名：按账号 id 存储（旧单账号数据的 id 即平台名，别名保持兼容）。 */
  static accountAlias(accountId: string): string {
    return `shiyun_cookie_${accountId}`;
  }

  static save(alias: string, secret: string): boolean {
    if (secret.length === 0) {
      return false;
    }
    try {
      asset.removeSync(SecretStore.aliasMap(alias));
    } catch (err) {
      // 不存在则忽略
    }
    const attributes: asset.AssetMap = new Map();
    attributes.set(asset.Tag.ALIAS, SecretStore.toBytes(alias));
    attributes.set(asset.Tag.SECRET, SecretStore.toBytes(secret));
    attributes.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
    try {
      asset.addSync(attributes);
      return true;
    } catch (err) {
      console.error(`[Shiyun] SecretStore.save failed for ${alias}`);
      return false;
    }
  }

  static get(alias: string): string {
    const query: asset.AssetMap = new Map();
    query.set(asset.Tag.ALIAS, SecretStore.toBytes(alias));
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
    try {
      const result: Array<asset.AssetMap> = asset.querySync(query);
      if (result.length === 0) {
        return '';
      }
      const secret = result[0].get(asset.Tag.SECRET);
      if (secret === undefined) {
        return '';
      }
      return SecretStore.fromBytes(secret as Uint8Array);
    } catch (err) {
      return '';
    }
  }

  static remove(alias: string): void {
    try {
      asset.removeSync(SecretStore.aliasMap(alias));
    } catch (err) {
      // 不存在则忽略
    }
  }
}
