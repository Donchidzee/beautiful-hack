import CoreMedia
import ImageIO
import ReplayKit

/// Runs while the protection is on: ReplayKit hands over every frame of the screen.
final class ScreenReaderHandler: RPBroadcastSampleHandler {
    private let reader = FrameReader()

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        ProtectionStore.isActive = true
        _ = RulesEngine.shared
        Task { await ProtectionActivity.start() }
    }

    override func broadcastFinished() {
        ProtectionStore.isActive = false
        Task { await ProtectionActivity.end() }
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              reader.claimFrame() else { return }
        let orientation = Self.orientation(of: sampleBuffer)
        // ReplayKit reuses the buffer only after this frame is released, and the reader keeps no other reference.
        nonisolated(unsafe) let frame = pixelBuffer
        Task { [reader] in await reader.read(frame, orientation: orientation) }
    }

    /// Landscape apps arrive rotated, and text is read only the right way up.
    private static func orientation(of sampleBuffer: CMSampleBuffer) -> CGImagePropertyOrientation {
        let value = CMGetAttachment(sampleBuffer, key: RPVideoSampleOrientationKey as CFString, attachmentModeOut: nil) as? NSNumber
        return value.flatMap { CGImagePropertyOrientation(rawValue: $0.uint32Value) } ?? .up
    }
}
