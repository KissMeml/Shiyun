/**
 * 账号凭证存储（支持同平台多账号）。
 * Cookie / Token 通过 SecretStore（HarmonyOS Asset Store Kit）按账号 id 加密保存到系统资产库，
 * preferences 只保留 id、平台、昵称、默认标记、时间等非敏感元数据；
 * 旧版本按平台单账号的明文凭证会在首次加载时自动迁移，账号 id 沿用平台 id 以兼容旧资产别名。
 */
import { PreferenceKeys, PreferencesStore } from './PreferencesStore';
import { SecretStore } from './SecretStore';

export interface Account {
  id: string;
  platform: string;
  nickname: string;
  cookie: string;
  updatedAt: number;
  /** 是否为该平台的默认账号（每个平台最多一个，解析/浏览/下载默认使用）。 */
  active: boolean;
  secure?: boolean;
}

function makeAccountId(platform: string): string {
  return `${platform}-${Date.now()}-${Math.floor(Math.random() * 100000)}`;
}

export class AccountStore {
  private items: Account[] = [];
  private loaded: boolean = false;

  private ensureLoaded(): void {
    if (this.loaded) {
      return;
    }
    this.loaded = true;
    const raw = PreferencesStore.getString(PreferenceKeys.ACCOUNTS, '');
    if (raw.length === 0) {
      this.items = [];
      return;
    }
    try {
      const loaded = JSON.parse(raw) as Account[];
      if (!Array.isArray(loaded)) {
        this.items = [];
        return;
      }
      let migrated = false;
      const seenIds: string[] = [];
      for (const item of loaded) {
        if (!item.platform || item.platform.length === 0) {
          continue;
        }
        if (!item.id || item.id.length === 0 || seenIds.indexOf(item.id) >= 0) {
          item.id = item.id && item.id.length > 0 && seenIds.indexOf(item.id) < 0 ? item.id : item.platform;
          if (seenIds.indexOf(item.id) >= 0) {
            item.id = makeAccountId(item.platform);
          }
          migrated = true;
        }
        seenIds.push(item.id);
        if (typeof item.active !== 'boolean') {
          item.active = false;
          migrated = true;
        }
        const alias = SecretStore.accountAlias(item.id);
        if (item.cookie && item.cookie.length > 0) {
          // 旧版本明文 Cookie：迁移到 Asset Store 加密存储
          const saved = SecretStore.save(alias, item.cookie);
          if (saved) {
            item.secure = true;
            migrated = true;
          }
        } else {
          const secret = SecretStore.get(alias);
          if (secret.length > 0) {
            item.cookie = secret;
            item.secure = true;
          }
        }
      }
      this.items = loaded;
      if (this.normalizeActive()) {
        migrated = true;
      }
      if (migrated) {
        this.persist();
      }
    } catch (err) {
      this.items = [];
    }
  }

  /** 保证每个平台恰有一个默认账号；返回是否有改动。 */
  private normalizeActive(): boolean {
    const platforms: string[] = [];
    for (const item of this.items) {
      if (platforms.indexOf(item.platform) < 0) {
        platforms.push(item.platform);
      }
    }
    let changed = false;
    for (const platform of platforms) {
      const group = this.items.filter((item: Account) => item.platform === platform);
      if (group.length === 0) {
        continue;
      }
      let activeCount = 0;
      for (const item of group) {
        if (item.active) {
          activeCount++;
        }
      }
      if (activeCount === 0) {
        group[0].active = true;
        changed = true;
      } else if (activeCount > 1) {
        let kept = false;
        for (const item of group) {
          if (item.active && !kept) {
            kept = true;
          } else if (item.active) {
            item.active = false;
            changed = true;
          }
        }
      }
    }
    return changed;
  }

  list(): Account[] {
    this.ensureLoaded();
    return this.items.map((item: Account) => this.copy(item));
  }

  /** 返回某平台的账号列表，默认账号排在前面。 */
  byPlatform(platform: string): Account[] {
    this.ensureLoaded();
    const group = this.items.filter((item: Account) => item.platform === platform);
    group.sort((a: Account, b: Account) => {
      if (a.active !== b.active) {
        return a.active ? -1 : 1;
      }
      return b.updatedAt - a.updatedAt;
    });
    return group.map((item: Account) => this.copy(item));
  }

  /** 获取某平台的默认账号（旧调用方按平台取当前生效账号时使用）。 */
  get(platform: string): Account | undefined {
    return this.active(platform);
  }

  active(platform: string): Account | undefined {
    this.ensureLoaded();
    const group = this.items.filter((item: Account) => item.platform === platform);
    if (group.length === 0) {
      return undefined;
    }
    const active = group.find((item: Account) => item.active);
    return this.copy(active !== undefined ? active : group[0]);
  }

  getById(id: string): Account | undefined {
    this.ensureLoaded();
    const found = this.items.find((item: Account) => item.id === id);
    return found !== undefined ? this.copy(found) : undefined;
  }

  /** 新增账号并设为该平台默认账号（不覆盖同平台已有账号）。 */
  addAccount(platform: string, nickname: string, cookie: string): Account {
    this.ensureLoaded();
    const now = Date.now();
    let id = makeAccountId(platform);
    while (this.items.some((item: Account) => item.id === id)) {
      id = makeAccountId(platform);
    }
    for (const item of this.items) {
      if (item.platform === platform && item.active) {
        item.active = false;
      }
    }
    const secure = SecretStore.save(SecretStore.accountAlias(id), cookie);
    const account: Account = {
      id: id,
      platform: platform,
      nickname: nickname,
      cookie: cookie,
      updatedAt: now,
      active: true,
      secure: secure
    };
    this.items.unshift(account);
    this.persist();
    return this.copy(account);
  }

  /** 重新登录并更新指定账号的凭证，保留其默认标记。 */
  updateAccount(id: string, nickname: string, cookie: string): Account | undefined {
    this.ensureLoaded();
    const existing = this.items.find((item: Account) => item.id === id);
    if (existing === undefined) {
      return undefined;
    }
    existing.nickname = nickname;
    existing.cookie = cookie;
    existing.updatedAt = Date.now();
    existing.secure = SecretStore.save(SecretStore.accountAlias(existing.id), cookie);
    if (!existing.active) {
      // 重新登录非默认账号时，不自动切换默认账号
    }
    this.persist();
    return this.copy(existing);
  }

  /** 兼容旧调用：有默认账号则更新，否则新增。 */
  upsert(platform: string, nickname: string, cookie: string): Account {
    this.ensureLoaded();
    const current = this.items.find((item: Account) => item.platform === platform && item.active);
    if (current !== undefined) {
      const updated = this.updateAccount(current.id, nickname, cookie);
      if (updated !== undefined) {
        return updated;
      }
    }
    return this.addAccount(platform, nickname, cookie);
  }

  setActive(id: string): boolean {
    this.ensureLoaded();
    const target = this.items.find((item: Account) => item.id === id);
    if (target === undefined) {
      return false;
    }
    for (const item of this.items) {
      if (item.platform === target.platform) {
        item.active = item.id === target.id;
      }
    }
    this.persist();
    return true;
  }

  /** 按账号 id 删除；兼容传入平台名（删除该平台默认账号）。 */
  remove(idOrPlatform: string): void {
    this.ensureLoaded();
    let target = this.items.find((item: Account) => item.id === idOrPlatform);
    if (target === undefined) {
      target = this.items.find((item: Account) => item.platform === idOrPlatform && item.active) ??
        this.items.find((item: Account) => item.platform === idOrPlatform);
    }
    if (target === undefined) {
      return;
    }
    const platform = target.platform;
    const targetId = target.id;
    const removedWasActive = target.active;
    SecretStore.remove(SecretStore.accountAlias(targetId));
    this.items = this.items.filter((item: Account) => item.id !== targetId);
    if (removedWasActive) {
      const remaining = this.items.find((item: Account) => item.platform === platform);
      if (remaining !== undefined) {
        remaining.active = true;
      }
    }
    this.normalizeActive();
    this.persist();
  }

  /** 备份导入：用备份中的账号完整替换现有账号（凭证重新加密写入 Asset Store）。 */
  replaceAll(incoming: Account[]): number {
    this.ensureLoaded();
    for (const item of this.items) {
      SecretStore.remove(SecretStore.accountAlias(item.id));
    }
    this.items = [];
    const seenIds: string[] = [];
    for (const raw of incoming) {
      const platform = (raw.platform ?? '').trim();
      const cookie = (raw.cookie ?? '').trim();
      if (platform.length === 0 || cookie.length === 0) {
        continue;
      }
      let id = (raw.id ?? '').trim();
      if (id.length === 0 || seenIds.indexOf(id) >= 0) {
        id = makeAccountId(platform);
        while (seenIds.indexOf(id) >= 0) {
          id = makeAccountId(platform);
        }
      }
      seenIds.push(id);
      const secure = SecretStore.save(SecretStore.accountAlias(id), cookie);
      const nickname = (raw.nickname ?? '').trim().length > 0 ? raw.nickname.trim() : platform;
      this.items.push({
        id: id,
        platform: platform,
        nickname: nickname,
        cookie: cookie,
        updatedAt: typeof raw.updatedAt === 'number' ? raw.updatedAt : Date.now(),
        active: raw.active === true,
        secure: secure
      });
    }
    this.normalizeActive();
    this.persist();
    return this.items.length;
  }

  /** 生成传给 Go 解析核的 cookies JSON：{"quark":"...","baidu":"..."}，每平台取默认账号。 */
  cookiesJson(): string {
    this.ensureLoaded();
    const map: Record<string, string> = {};
    const platforms: string[] = [];
    for (const item of this.items) {
      if (platforms.indexOf(item.platform) < 0) {
        platforms.push(item.platform);
      }
    }
    for (const platform of platforms) {
      const active = this.active(platform);
      if (active !== undefined && active.cookie.length > 0) {
        map[platform] = active.cookie;
      }
    }
    return JSON.stringify(map);
  }

  private persist(): void {
    const metas: Account[] = [];
    for (const item of this.items) {
      const meta = this.copy(item);
      if (meta.secure === true) {
        meta.cookie = '';
      }
      metas.push(meta);
    }
    PreferencesStore.putString(PreferenceKeys.ACCOUNTS, JSON.stringify(metas));
  }

  private copy(item: Account): Account {
    return {
      id: item.id,
      platform: item.platform,
      nickname: item.nickname,
      cookie: item.cookie,
      updatedAt: item.updatedAt,
      active: item.active,
      secure: item.secure
    };
  }
}

let instance: AccountStore | null = null;

export function accountStore(): AccountStore {
  if (!instance) {
    instance = new AccountStore();
  }
  return instance;
}
