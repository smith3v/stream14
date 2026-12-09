import AVFoundation
import HaishinKit

/// Fixed landscape media contract. The selected value is frozen from preview open
/// through capture close; no component derives dimensions from screen points.
nonisolated enum SessionProfile: String, CaseIterable, Identifiable, Sendable {
    case fullHD = "1080p30"
    case hd = "720p30"
    case fullHDEconomy = "1080p30-economy"
    case fullHDBalanced = "1080p30-balanced"
    case hdEconomy = "720p30-economy"
    case hdBalanced = "720p30-balanced"

    // Keep the original raw values for High quality: existing preferences,
    // recording metadata and recovery journals retain their exact meaning.
    nonisolated enum Resolution: String, CaseIterable, Identifiable, Sendable {
        case fullHD = "1080p30", hd = "720p30"
        var id: String { rawValue }
    }

    nonisolated enum Bitrate: String, CaseIterable, Identifiable, Sendable {
        case economy = "Economy", balanced = "Balanced", high = "High quality"
        var id: String { rawValue }
    }

    var resolution: Resolution {
        switch self {
        case .fullHD, .fullHDEconomy, .fullHDBalanced: .fullHD
        case .hd, .hdEconomy, .hdBalanced: .hd
        }
    }

    var bitrate: Bitrate {
        switch self {
        case .fullHDEconomy, .hdEconomy: .economy
        case .fullHDBalanced, .hdBalanced: .balanced
        case .fullHD, .hd: .high
        }
    }

    init(resolution: Resolution, bitrate: Bitrate) {
        switch (resolution, bitrate) {
        case (.fullHD, .economy): self = .fullHDEconomy
        case (.fullHD, .balanced): self = .fullHDBalanced
        case (.fullHD, .high): self = .fullHD
        case (.hd, .economy): self = .hdEconomy
        case (.hd, .balanced): self = .hdBalanced
        case (.hd, .high): self = .hd
        }
    }

    var youtubeResolution: String { resolution == .hd ? "720p" : "1080p" }

    var id: String { rawValue }
    var width: Int { resolution == .fullHD ? 1920 : 1280 }
    var height: Int { resolution == .fullHD ? 1080 : 720 }
    var size: CGSize { CGSize(width: width, height: height) }
    var videoBitRate: Int {
        switch self {
        case .fullHDEconomy: 7_000_000
        case .fullHDBalanced: 10_000_000
        case .fullHD: 14_000_000
        case .hdEconomy: 4_000_000
        case .hdBalanced: 6_000_000
        case .hd: 8_000_000
        }
    }
    var frameRate: Double { 30 }
    var audioSampleRate: Double { 44_100 }
    var audioChannels: UInt32 { 2 }
    var audioBitRate: Int { 128_000 }
    var keyframeSeconds: Int { 2 }
    var bitrateValueLabel: String { "\(videoBitRate / 1_000_000) Mbps" }
    var label: String { "\(resolution.rawValue) · \(bitrateValueLabel)" }
    var bitrateLabel: String { "\(bitrate.rawValue) · \(bitrateValueLabel)" }
    static let preferenceKey = "sessionProfile"

    static func saved(in defaults: UserDefaults = .standard) -> Self {
        defaults.string(forKey: preferenceKey).flatMap(Self.init(rawValue:)) ?? .fullHD
    }

    func audioSettings(muted: Bool) -> AudioMixerSettings {
        AudioMixerSettings(sampleRate: audioSampleRate, channels: audioChannels, isMuted: muted)
    }

    var videoSettings: [String: Any] {
        [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
         AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
             AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
             AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
         AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: videoBitRate,
             AVVideoMaxKeyFrameIntervalDurationKey: keyframeSeconds,
             AVVideoExpectedSourceFrameRateKey: frameRate]]
    }

    var audioSettings: [String: Any] {
        [AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: audioSampleRate,
         AVNumberOfChannelsKey: audioChannels, AVEncoderBitRateKey: audioBitRate]
    }
}
