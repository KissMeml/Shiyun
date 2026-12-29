declare module '@hms.core.scan.scanBarcode' {
  export interface HmsScanOptions {
    scanTypes?: Array<number>;
    enableMultiMode?: boolean;
    enableAlbum?: boolean;
  }

  export interface HmsScanResult {
    scanType: number;
    originalValue: string;
  }

  const scanBarcode: {
    startScanForResult(context: object, options?: HmsScanOptions): Promise<HmsScanResult>;
  };
  export default scanBarcode;
}
