import AVFoundation
import SwiftUI

final class CameraManager: NSObject, ObservableObject {
    let session = AVCaptureSession()

    @Published private(set) var isRunning = false
    @Published private(set) var setupFailedMessage: String?

    private let sessionQueue = DispatchQueue(label: "com.tracelight.camera.session")

    func start() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            startSessionOnQueue()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard let self else { return }
                if granted {
                    self.startSessionOnQueue()
                } else {
                    DispatchQueue.main.async {
                        self.setupFailedMessage = "Camera access is required to show your paper."
                    }
                }
            }
        default:
            setupFailedMessage = "Camera access is required to show your paper. Enable it in Settings."
        }
    }

    private func startSessionOnQueue() {
        sessionQueue.async { [weak self] in
            self?.configureIfNeeded()
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
            DispatchQueue.main.async { self.isRunning = true }
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
            DispatchQueue.main.async { self.isRunning = false }
        }
    }

    private func configureIfNeeded() {
        guard session.inputs.isEmpty else { return }

        session.beginConfiguration()
        session.sessionPreset = .high

        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input)
        else {
            session.commitConfiguration()
            DispatchQueue.main.async {
                self.setupFailedMessage = "Could not open the rear camera."
            }
            return
        }

        session.addInput(input)
        session.commitConfiguration()
    }
}
