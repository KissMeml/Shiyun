export interface EngineSnapshot {
  taskId: number;
  generation: number;
  state: number;
  error: number;
  downloadedBytes: number;
  durableBytes: number;
  wireBytes: number;
  totalBytes: number;
  requestCount: number;
  activeRequests: number;
  peakActiveRequests: number;
  httpStatus: number;
  sha256: string;
  message: string;
}

export interface EngineEvent extends EngineSnapshot {
  sequence: number;
  kind: number;
}

export interface SubmitOptions {
  url: string;
  destination: string;
  stableKey?: string;
  expectedSha256?: string;
  headers?: Record<string, string>;
  connections?: number;
  windowBytes?: number;
  connectTimeoutMs?: number;
  readTimeoutMs?: number;
  username?: string;
  password?: string;
  proxy?: string;
  caBundle?: string;
  dohUrl?: string;
  httpVersion?: number;
  insecureTls?: boolean;
  autoConcurrency?: boolean;
  skipFinalHash?: boolean;
  slowStart?: boolean;
  disableDynamicSplit?: boolean;
  disableTailAssist?: boolean;
  retries?: number;
  maxConnectionsPerHost?: number;
  cooldownGroup?: string;
}

export interface TransferStats {
  reusedBytes: number;
  invalidatedBytes: number;
  tailHandoffs: number;
  rangeBytes: number;
  concurrencyTarget: number;
  identity: number;
}

export interface HttpMetrics {
  finishedRequests: number;
  newConnections: number;
  negotiatedVersions: number;
  activeStreams: number;
  activeConnections: number;
  peakConnections: number;
}

export const create: (directory: string, maxActiveTasks: number, maxTotalConnections: number, bufferBudgetBytes: number) => number;
export const destroy: (handle: number) => void;
export const capabilities: () => string;
export const networkChanged: (handle: number) => void;
export const setSpeedLimit: (handle: number, bytesPerSecond: number) => void;
export const setMaxActiveTasks: (handle: number, maxActiveTasks: number) => void;
export const taskSetSpeedLimit: (handle: number, taskId: number, bytesPerSecond: number) => void;
export const submit: (handle: number, options: SubmitOptions) => number;
export const query: (handle: number, taskId: number) => EngineSnapshot;
export const poll: (handle: number, capacity: number) => EngineEvent[];
export const wait: (handle: number, capacity: number, timeoutMs: number) => EngineEvent[];
export const control: (handle: number, taskId: number, command: number) => void;
export const forget: (handle: number, taskId: number) => void;
export const replaceSource: (handle: number, taskId: number, url: string, headers?: Record<string, string>) => void;
export const transferStats: (handle: number, taskId: number) => TransferStats;
export const httpMetrics: (handle: number, taskId: number) => HttpMetrics;
