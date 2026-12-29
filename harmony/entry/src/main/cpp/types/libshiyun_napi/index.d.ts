export const providers: () => string;
export const resolve: (text: string, manualPwd: string, cookiesJson: string) => string;
export const listShareDir: (itemJson: string, cookiesJson: string) => string;
export const resolveDownloadLink: (itemJson: string, cookiesJson: string) => string;
export const verifyLoginCookie: (platform: string, cookie: string) => string;
export const listDriveDir: (platform: string, cookie: string, parentId: string, keyword: string) => string;
export const loginWithPassword: (platform: string, username: string, password: string) => string;
export const loginXunleiPassword: (username: string, password: string) => string;
export const sendSmsCode: (platform: string, phone: string) => string;
export const loginWithSms: (platform: string, code: string) => string;

export const createShareLink: (platform: string, cookie: string, itemsJson: string, passcode: string, expireDays: string) => string;
export const moveDriveItems: (platform: string, cookie: string, itemsJson: string, destParentId: string) => string;
export const uploadLocalFile: (platform: string, cookie: string, parentId: string, localPath: string) => string;
