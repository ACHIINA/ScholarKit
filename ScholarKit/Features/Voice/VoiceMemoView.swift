import SwiftUI
import SwiftData
import AVFoundation
import Speech

struct VoiceMemoView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \VoiceMemoItem.createdAt, order: .reverse) private var memos: [VoiceMemoItem]
    @StateObject private var speech = SpeechService()
    @StateObject private var recorder = VoiceRecorder()
    @State private var showPermissionAlert = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 録音コントロール
                RecorderControl(speech: speech, recorder: recorder) { savedMemo in
                    context.insert(savedMemo)
                }
                .padding()

                Divider()

                // 録音一覧
                List {
                    ForEach(memos) { memo in
                        VoiceMemoRow(memo: memo)
                    }
                    .onDelete { offsets in
                        for i in offsets { context.delete(memos[i]) }
                    }
                }
            }
            .navigationTitle("ボイスメモ")
            .task {
                let ok = await speech.requestPermission()
                if !ok { showPermissionAlert = true }
            }
            .alert("マイクの許可が必要です", isPresented: $showPermissionAlert) {
                Button("設定を開く") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("キャンセル", role: .cancel) {}
            }
        }
    }
}

struct RecorderControl: View {
    @ObservedObject var speech: SpeechService
    @ObservedObject var recorder: VoiceRecorder
    let onSave: (VoiceMemoItem) -> Void

    var body: some View {
        VStack(spacing: 16) {
            // 波形ビジュアル（プレースホルダー）
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(.systemGray6))
                .frame(height: 60)
                .overlay {
                    if recorder.isRecording {
                        Text("録音中...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .lineLimit(2)
                    } else {
                        Text("録音ボタンを押して開始").font(.caption).foregroundStyle(.tertiary)
                    }
                }

            // 録音ボタン
            Button {
                if recorder.isRecording {
                    let duration = recorder.elapsedSeconds
                    recorder.stopRecording()
                    if let url = recorder.currentFileURL {
                        let item = VoiceMemoItem(audioFilename: url.lastPathComponent)
                        item.duration = duration
                        onSave(item)
                        // バッチ文字起こし（録音停止後に非同期で実行）
                        Task {
                            item.transcript = (try? await speech.transcribeFile(url: url)) ?? ""
                        }
                    }
                } else {
                    recorder.startRecording()
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(recorder.isRecording ? Color.red : Color.blue)
                        .frame(width: 64, height: 64)
                    Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill")
                        .foregroundStyle(.white)
                        .font(.title2)
                }
            }

            if recorder.isRecording {
                Text(recorder.elapsedSeconds.formatted(.number.precision(.fractionLength(0))) + " 秒")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct VoiceMemoRow: View {
    let memo: VoiceMemoItem
    @StateObject private var player = AudioPlayer()

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Button {
                    player.toggle(filename: memo.audioFilename)
                } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.blue)
                }
                VStack(alignment: .leading) {
                    Text(memo.title).font(.body)
                    Text(memo.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text(formatDuration(memo.duration))
                    .font(.caption).foregroundStyle(.secondary)
            }
            if !memo.transcript.isEmpty {
                Text(memo.transcript)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .padding(.leading, 40)
            }
        }
        .padding(.vertical, 4)
    }

    private func formatDuration(_ s: Double) -> String {
        let m = Int(s) / 60
        let sec = Int(s) % 60
        return String(format: "%d:%02d", m, sec)
    }
}

@MainActor
class VoiceRecorder: NSObject, ObservableObject {
    @Published var elapsedSeconds: Double = 0
    @Published var isRecording = false
    private(set) var currentFileURL: URL?
    private var audioEngine = AVAudioEngine()
    private var audioFile: AVAudioFile?
    private var timer: Timer?

    func startRecording() {
        let filename = "voice_\(Int(Date().timeIntervalSince1970)).caf"
        let url = FileService.voiceDir.appendingPathComponent(filename)
        currentFileURL = url

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try? session.setActive(true, options: .notifyOthersOnDeactivation)

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        audioFile = try? AVAudioFile(forWriting: url, settings: format.settings)

        inputNode.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            try? self?.audioFile?.write(from: buffer)
        }

        audioEngine.prepare()
        try? audioEngine.start()
        isRecording = true
        elapsedSeconds = 0
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.elapsedSeconds += 0.5 }
        }
    }

    func stopRecording() {
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        audioFile = nil
        timer?.invalidate()
        timer = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false)
    }
}

@MainActor
class AudioPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var isPlaying = false
    private var player: AVAudioPlayer?

    func toggle(filename: String) {
        if isPlaying {
            player?.stop()
            isPlaying = false
            return
        }
        let url = FileService.voiceDir.appendingPathComponent(filename)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        player?.play()
        isPlaying = true
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.isPlaying = false }
    }
}
