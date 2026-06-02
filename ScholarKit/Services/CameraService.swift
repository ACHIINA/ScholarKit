import AVFoundation
import UIKit
import Combine
import Vision
import SwiftUI

@MainActor
class CameraService: NSObject, ObservableObject {
    @Published var capturedImages: [UIImage] = []
    @Published var isRunning = false
    @Published var error: String?
    @Published var isDocumentDetected = false

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let videoQueue = DispatchQueue(label: "sk.videoQueue", qos: .userInitiated)
    private var intervalTimer: Timer?
    private var intervalSeconds: Double = 5

    // Video queue からアクセスするフラグ（@unchecked Sendable でデータ競合を許容）
    private let flags = VideoFlags()

    func setup() async {
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            error = "カメラの許可が必要です"
            return
        }

        session.beginConfiguration()
        session.sessionPreset = .photo

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            error = "カメラが利用できません"
            session.commitConfiguration()
            return
        }
        session.addInput(input)

        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
        }

        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
            videoOutput.setSampleBufferDelegate(self, queue: videoQueue)
        }

        session.commitConfiguration()
    }

    func start() {
        guard !session.isRunning else { return }
        Task.detached { [weak self] in
            await self?.session.startRunning()
        }
        isRunning = true
    }

    func stop() {
        stopInterval()
        Task.detached { [weak self] in
            await self?.session.stopRunning()
        }
        isRunning = false
    }

    func setDocumentDetection(_ enabled: Bool) {
        flags.detectEnabled = enabled
        if !enabled {
            isDocumentDetected = false
            flags.frameCount = 0
        }
    }

    func capturePhoto() {
        var settings = AVCapturePhotoSettings()
        settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    func startInterval(seconds: Double = 5) {
        intervalSeconds = seconds
        stopInterval()
        intervalTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.capturePhoto()
            }
        }
    }

    func stopInterval() {
        intervalTimer?.invalidate()
        intervalTimer = nil
    }
}

// MARK: - Photo Capture Delegate

extension CameraService: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                 didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        guard let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else { return }
        Task { @MainActor in
            self.capturedImages.append(image)
        }
    }
}

// MARK: - Video Data Delegate（書類リアルタイム検出）

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard flags.detectEnabled else { return }
        flags.frameCount += 1
        guard flags.frameCount % 10 == 0 else { return }   // ~3fps

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let request = VNDetectRectanglesRequest { [weak self] req, _ in
            let found = (req.results as? [VNRectangleObservation])?.isEmpty == false
            Task { @MainActor [weak self] in
                withAnimation(.easeInOut(duration: 0.2)) {
                    self?.isDocumentDetected = found
                }
            }
        }
        request.minimumConfidence = 0.55
        request.maximumObservations = 3
        request.minimumAspectRatio = 0.3

        // ポートレート向きで処理（センサー横位置 → .right で縦に）
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right, options: [:])
        try? handler.perform([request])
    }
}

// MARK: - Helper

private final class VideoFlags: @unchecked Sendable {
    var detectEnabled = false
    var frameCount = 0
}
