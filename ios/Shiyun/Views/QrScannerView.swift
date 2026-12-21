import SwiftUI
import AVFoundation
import CoreImage
import PhotosUI
import UIKit

struct QrScannerView: View {
    let onCode: (String) -> Void
    @State private var authorized = false
    @State private var denied = false
    @State private var showPhotoPicker = false
    @State private var photoMessage: String?

    var body: some View {
        ZStack {
            Group {
                if authorized {
                    ScannerRepresentable(onCode: onCode)
                } else if denied {
                    VStack(spacing: 12) {
                        Image(systemName: "camera.fill")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text(L10n.t("无法访问相机", "Camera access is unavailable"))
                            .font(.headline)
                        Text(L10n.t("请在系统设置中允许「拾云」访问相机后再扫码。",
                                    "Allow Shiyun to access the camera in Settings to scan QR codes."))
                            .font(.footnote)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(24)
                } else {
                    ProgressView()
                }
            }
            VStack {
                Spacer()
                Button {
                    showPhotoPicker = true
                } label: {
                    Label(L10n.t("从相册识别二维码", "Pick QR from Photos"), systemImage: "photo.on.rectangle.angled")
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.6))
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .padding(.bottom, 24)
            }
            if let photoMessage {
                Text(photoMessage)
                    .font(.footnote)
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.7))
                    .clipShape(Capsule())
            }
        }
        .sheet(isPresented: $showPhotoPicker) {
            PhotoQrPicker(
                onImage: { image in
                    showPhotoPicker = false
                    handlePickedImage(image)
                },
                onCancel: {
                    showPhotoPicker = false
                }
            )
        }
        .onAppear(perform: requestAccess)
    }

    private func handlePickedImage(_ image: UIImage) {
        if let code = QrImageDecoder.decode(image) {
            onCode(code)
            return
        }
        photoMessage = L10n.t("未在所选图片中识别到二维码", "No QR code found in the selected image")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            photoMessage = nil
        }
    }

    private func requestAccess() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            authorized = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    authorized = granted
                    denied = !granted
                }
            }
        default:
            denied = true
        }
    }
}

private struct ScannerRepresentable: UIViewControllerRepresentable {
    let onCode: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerViewController {
        let controller = ScannerViewController()
        controller.onCode = onCode
        return controller
    }

    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {
        uiViewController.onCode = onCode
    }
}

final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: ((String) -> Void)?
    private let session = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var handled = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureSession()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !session.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.startRunning()
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if session.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.stopRunning()
            }
        }
    }

    private func configureSession() {
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            return
        }
        session.beginConfiguration()
        session.addInput(input)
        let output = AVCaptureMetadataOutput()
        if session.canAddOutput(output) {
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            if output.availableMetadataObjectTypes.contains(.qr) {
                output.metadataObjectTypes = [.qr]
            }
        }
        session.commitConfiguration()
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        previewLayer = layer
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard !handled else { return }
        for object in metadataObjects {
            guard let code = object as? AVMetadataMachineReadableCodeObject,
                  code.type == .qr,
                  let value = code.stringValue,
                  !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                continue
            }
            handled = true
            session.stopRunning()
            onCode?(value)
            return
        }
    }
}

private struct PhotoQrPicker: UIViewControllerRepresentable {
    let onImage: (UIImage) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onImage: onImage, onCancel: onCancel)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        private let onImage: (UIImage) -> Void
        private let onCancel: () -> Void

        init(onImage: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
            self.onImage = onImage
            self.onCancel = onCancel
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else {
                onCancel()
                return
            }
            provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    if let image = object as? UIImage {
                        self.onImage(image)
                    } else {
                        self.onCancel()
                    }
                }
            }
        }
    }
}

private enum QrImageDecoder {
    static func decode(_ image: UIImage) -> String? {
        let imageOptions: [CIImageOption: Any] = [.applyOrientationProperty: true]
        let detectorOptions: [String: Any] = [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        guard let ciImage = CIImage(image: image, options: imageOptions) else {
            return nil
        }
        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: nil,
            options: detectorOptions
        )
        for feature in detector?.features(in: ciImage) ?? [] {
            guard let qr = feature as? CIQRCodeFeature else { continue }
            let message = qr.messageString?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !message.isEmpty {
                return message
            }
        }
        return nil
    }
}
