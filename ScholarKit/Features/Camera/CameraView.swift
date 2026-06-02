import SwiftUI
import AVFoundation
import SwiftData

struct CameraView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ScanSession.createdAt, order: .reverse) private var sessions: [ScanSession]

    @StateObject private var camera = CameraService()
    @State private var mode: CameraMode = .manual
    @State private var intervalSeconds: Double = 5
    @State private var isIntervalRunning = false

    @State private var currentSession: ScanSession?
    @State private var showSessionPicker = false
    @State private var showNewSessionSheet = false
    @State private var showSessionList = false

    @State private var docScanResult: DocScanSheetItem?
    @State private var isScanProcessing = false
    @State private var ocrResult: OCRResult?

    enum CameraMode: String, CaseIterable {
        case manual   = "手動"
        case interval = "インターバル"
        case scan     = "書類スキャン"
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // ── フルスクリーン カメラプレビュー ─────────────
            Color.black.ignoresSafeArea()

            CameraPreviewView(session: camera.session)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()

            // ── 書類スキャン オーバーレイ ─────────────────────
            if mode == .scan {
                ScanGuideOverlay(isDocDetected: camera.isDocumentDetected)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            // ── スキャン処理中 ────────────────────────────────
            if isScanProcessing {
                Color.black.opacity(0.65).ignoresSafeArea()
                VStack(spacing: 14) {
                    ProgressView().tint(.white).scaleEffect(1.4)
                    Text("書類を処理中…")
                        .font(.callout.bold())
                        .foregroundStyle(.white)
                    Text("指・背景を除去しています")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                }
            }

            // ── 上部: セッションバナー ────────────────────────
            VStack {
                sessionBanner
                    .padding(.horizontal, 14)
                    .padding(.top, 8)
                Spacer()
            }

            // ── 下部: コントロール ────────────────────────────
            VStack(spacing: 0) {
                // グラデーション境界
                LinearGradient(
                    colors: [.clear, .black.opacity(0.85)],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: 36)
                .allowsHitTesting(false)

                VStack(spacing: 10) {
                    if mode == .interval {
                        HStack {
                            Text("間隔: \(Int(intervalSeconds))秒")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.85))
                            Slider(value: $intervalSeconds, in: 1...30, step: 1)
                                .tint(.white)
                        }
                        .padding(.horizontal, 20)
                    }

                    Picker("", selection: $mode) {
                        ForEach(CameraMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 20)

                    shutterRow
                        .padding(.bottom, 24)
                }
                .padding(.top, 8)
                .background(Color.black.opacity(0.85).ignoresSafeArea(edges: .bottom))
            }

            if let err = camera.error {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(8)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(.bottom, 200)
            }
        }
        .background(Color.black)
        .ignoresSafeArea(edges: .bottom)
        .navigationTitle("カメラ")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .task {
            await camera.setup()
            camera.start()
            camera.setDocumentDetection(mode == .scan)
        }
        .onChange(of: mode) { _, newMode in
            camera.setDocumentDetection(newMode == .scan)
        }
        .onDisappear {
            camera.stop()
            camera.setDocumentDetection(false)
        }
        .sheet(isPresented: $showNewSessionSheet) {
            NewSessionSheet { name in createSession(name: name) }
        }
        .sheet(isPresented: $showSessionList) {
            ScanSessionListView(currentSession: $currentSession)
        }
        .sheet(item: $docScanResult) { item in
            DocumentScanResultView(item: item)
        }
        .sheet(item: $ocrResult) { result in
            OCRResultView(result: result)
        }
    }

    // MARK: - Sub Views

    private var sessionBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "tray.2.fill")
                .foregroundStyle(Color.skIndigo)
                .font(.callout)

            if let s = currentSession {
                VStack(alignment: .leading, spacing: 1) {
                    Text(s.title)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    Text("\(s.imageCount) 枚")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("セッションなし")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button { showNewSessionSheet = true } label: {
                Label("新規", systemImage: "plus.circle.fill")
                    .font(.caption.bold())
                    .foregroundStyle(Color.skIndigo)
            }
        }
        .padding(10)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .shadow(color: .black.opacity(0.15), radius: 4, y: 1)
    }

    private var shutterRow: some View {
        HStack(spacing: 0) {
            Button { showSessionList = true } label: {
                sessionThumbnail
            }
            .frame(maxWidth: .infinity)

            Button { handleShutter() } label: {
                shutterShape
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: 2) {
                Text("\(currentSession?.imageCount ?? 0)")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Text("枚")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
            }
            .frame(width: 56, height: 56)
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16)
    }

    private var sessionThumbnail: some View {
        Group {
            if let fn = currentSession?.imageFilenames.last,
               let img = UIImage(contentsOfFile: FileService.archiveURL(for: fn).path) {
                Image(uiImage: img)
                    .resizable().scaledToFill()
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.3), lineWidth: 1))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.15))
                    .frame(width: 52, height: 52)
                    .overlay { Image(systemName: "photo.stack").foregroundStyle(.white.opacity(0.6)) }
            }
        }
    }

    private var shutterShape: some View {
        ZStack {
            Circle()
                .fill(mode == .interval && isIntervalRunning ? Color.red : Color.white)
                .frame(width: 68, height: 68)
            Circle()
                .stroke(Color.white.opacity(0.8), lineWidth: 3)
                .frame(width: 82, height: 82)
            if mode == .scan {
                Image(systemName: camera.isDocumentDetected ? "doc.viewfinder.fill" : "viewfinder")
                    .foregroundStyle(camera.isDocumentDetected ? Color.green : Color.black)
                    .font(.title2)
                    .animation(.easeInOut(duration: 0.2), value: camera.isDocumentDetected)
            } else if mode == .interval && isIntervalRunning {
                Image(systemName: "stop.fill").foregroundStyle(.white).font(.title2)
            }
        }
    }

    // MARK: - Actions

    private func createSession(name: String) {
        let session = ScanSession(title: name)
        context.insert(session)
        currentSession = session
    }

    private func handleShutter() {
        if currentSession == nil {
            let session = ScanSession()
            context.insert(session)
            currentSession = session
        }

        if mode == .interval {
            if isIntervalRunning {
                camera.stopInterval(); isIntervalRunning = false
            } else {
                camera.startInterval(seconds: intervalSeconds); isIntervalRunning = true
            }
        } else {
            camera.capturePhoto()
            Task {
                try? await Task.sleep(nanoseconds: 500_000_000)
                await saveLatestPhoto()
                if mode == .scan {
                    await runDocumentScan()
                }
            }
        }
    }

    private func saveLatestPhoto() async {
        guard let image = camera.capturedImages.last,
              let session = currentSession else { return }
        if let fn = try? FileService.saveImage(image,
            name: "scan_\(session.id.uuidString.prefix(8))_\(session.imageCount).jpg") {
            session.imageFilenames.append(fn)
        }
    }

    private func runDocumentScan() async {
        guard let image = camera.capturedImages.last else { return }
        isScanProcessing = true
        let result = await VisionService.processDocumentScan(image: image)
        docScanResult = DocScanSheetItem(id: UUID(), scanResult: result)
        isScanProcessing = false
    }
}

// MARK: - Scan Guide Overlay（フルスクリーン書類検出ガイド）

struct ScanGuideOverlay: View {
    let isDocDetected: Bool

    private let hPad: CGFloat = 32
    private let vPadRatio: CGFloat = 0.18

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let vPad = h * vPadRatio
            let guideW = w - hPad * 2
            let guideH = h - vPad * 2
            let cx = w / 2
            let cy = h / 2
            let color: Color = isDocDetected ? .green : .yellow

            ZStack {
                // コーナーマーカー
                ScanCornerMarker(color: color)
                    .frame(width: guideW, height: guideH)
                    .position(x: cx, y: cy)

                // ガイド枠（薄い線）
                RoundedRectangle(cornerRadius: 3)
                    .stroke(color.opacity(0.55), lineWidth: 1.5)
                    .frame(width: guideW, height: guideH)
                    .position(x: cx, y: cy)
                    .animation(.easeInOut(duration: 0.25), value: isDocDetected)

                // ステータスラベル
                Text(isDocDetected ? "書類を検出しました ✓" : "書類をフレームに合わせてください")
                    .font(.caption.bold())
                    .foregroundStyle(color)
                    .shadow(color: .black.opacity(0.9), radius: 4)
                    .position(x: cx, y: cy + guideH / 2 + 22)
                    .animation(.easeInOut(duration: 0.25), value: isDocDetected)
            }
        }
    }
}

// MARK: - Corner Marker

struct ScanCornerMarker: View {
    var color: Color = .yellow

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let len: CGFloat = 28
            let thick: CGFloat = 3

            ZStack {
                ForEach(corners(w: w, h: h, len: len), id: \.0) { _, path in
                    path.stroke(color, lineWidth: thick)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: color)
        }
    }

    private func corners(w: CGFloat, h: CGFloat, len: CGFloat) -> [(Int, Path)] {
        [
            (0, cornerPath(at: .zero,            dx:  len, dy:  len)),
            (1, cornerPath(at: CGPoint(x: w, y: 0), dx: -len, dy:  len)),
            (2, cornerPath(at: CGPoint(x: 0, y: h), dx:  len, dy: -len)),
            (3, cornerPath(at: CGPoint(x: w, y: h), dx: -len, dy: -len)),
        ]
    }

    private func cornerPath(at pt: CGPoint, dx: CGFloat, dy: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: pt.x + dx, y: pt.y))
        path.addLine(to: pt)
        path.addLine(to: CGPoint(x: pt.x, y: pt.y + dy))
        return path
    }
}

// MARK: - New Session Sheet

struct NewSessionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onCreate: (String) -> Void
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("セッション名") {
                    TextField("例: 田中2020 第3章", text: $name)
                }
                Section {
                    Text("本や章ごとに撮影をまとめる単位です。\n空のまま作成すると日時が名前になります。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("新規セッション")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("作成") { onCreate(name); dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Session List View

struct ScanSessionListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ScanSession.createdAt, order: .reverse) private var sessions: [ScanSession]
    @Binding var currentSession: ScanSession?
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSession: ScanSession?

    var body: some View {
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    ContentUnavailableView(
                        "セッションがありません",
                        systemImage: "tray.2",
                        description: Text("カメラ画面の「新規」ボタンでセッションを作成してください")
                    )
                } else {
                    List {
                        ForEach(sessions) { session in
                            Button {
                                selectedSession = session
                            } label: {
                                SessionRow(session: session, isCurrent: currentSession?.id == session.id)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { offsets in
                            for i in offsets { context.delete(sessions[i]) }
                        }
                    }
                }
            }
            .navigationTitle("スキャンセッション")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
        .sheet(item: $selectedSession) { session in
            ScanSessionDetailView(session: session, currentSession: $currentSession)
        }
    }
}

struct SessionRow: View {
    let session: ScanSession
    let isCurrent: Bool

    private let thumbSize: CGFloat = 44

    var body: some View {
        HStack(spacing: 12) {
            if let fn = session.imageFilenames.first,
               let img = UIImage(contentsOfFile: FileService.archiveURL(for: fn).path) {
                Image(uiImage: img)
                    .resizable().scaledToFill()
                    .frame(width: thumbSize, height: thumbSize)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(.systemGray5))
                    .frame(width: thumbSize, height: thumbSize)
                    .overlay { Image(systemName: "photo").foregroundStyle(.tertiary).font(.caption) }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(session.title)
                        .font(.system(size: 14, weight: .medium))
                        .lineLimit(1)
                    if isCurrent {
                        Text("現在")
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(Color.skIndigo)
                            .clipShape(Capsule())
                    }
                }
                HStack(spacing: 8) {
                    Label("\(session.imageCount)枚", systemImage: "photo")
                        .font(.caption).foregroundStyle(.secondary)
                    if session.pdfFilename != nil {
                        Label("PDF", systemImage: "doc.richtext")
                            .font(.caption).foregroundStyle(.green)
                    }
                    if !session.ocrText.isEmpty {
                        Label("OCR", systemImage: "text.viewfinder")
                            .font(.caption).foregroundStyle(.blue)
                    }
                }
                Text(session.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2).foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Session Detail

struct ScanSessionDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var session: ScanSession
    @Binding var currentSession: ScanSession?

    @State private var isCreatingPDF = false
    @State private var isOCRing = false
    @State private var ocrProgress: (Int, Int) = (0, 0)
    @State private var errorMessage: String?
    @State private var showShareSheet = false
    @State private var shareItems: [Any] = []
    @State private var savedToArchive = false

    private let columns = [GridItem(.adaptive(minimum: 90))]

    private var images: [UIImage] {
        session.imageFilenames.compactMap { fn in
            UIImage(contentsOfFile: FileService.archiveURL(for: fn).path)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if images.isEmpty {
                        ContentUnavailableView(
                            "写真がありません",
                            systemImage: "camera",
                            description: Text("カメラでこのセッションに撮影してください")
                        )
                        .padding(.top, 40)
                    } else {
                        LazyVGrid(columns: columns, spacing: 4) {
                            ForEach(Array(images.enumerated()), id: \.offset) { idx, img in
                                ZStack(alignment: .bottomLeading) {
                                    Image(uiImage: img)
                                        .resizable().scaledToFill()
                                        .frame(minWidth: 90, minHeight: 90)
                                        .clipped()
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    Text("\(idx + 1)")
                                        .font(.caption2.bold())
                                        .foregroundStyle(.white)
                                        .padding(3)
                                        .background(Color.black.opacity(0.5))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                        .padding(4)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    if !images.isEmpty {
                        VStack(spacing: 12) {
                            ActionButton(
                                title: session.pdfFilename == nil ? "PDF を作成" : "PDF を再作成",
                                subtitle: "\(images.count) 枚 → 1つの PDF ファイル",
                                icon: "doc.richtext.fill",
                                color: .red,
                                isLoading: isCreatingPDF
                            ) {
                                Task { await createPDF() }
                            }

                            ActionButton(
                                title: session.ocrText.isEmpty ? "一括 OCR テキスト化" : "OCR を再実行",
                                subtitle: isOCRing
                                    ? "\(ocrProgress.0)/\(ocrProgress.1) ページ処理中…"
                                    : "\(images.count) ページを自動でテキスト化",
                                icon: "text.viewfinder",
                                color: Color.skIndigo,
                                isLoading: isOCRing
                            ) {
                                Task { await runBatchOCR() }
                            }

                            if session.pdfFilename != nil || !session.ocrText.isEmpty {
                                ActionButton(
                                    title: savedToArchive ? "保管庫に追加済み ✓" : "保管庫に保存",
                                    subtitle: "PDF とテキストを一次資料として登録",
                                    icon: "archivebox.fill",
                                    color: .green,
                                    isLoading: false
                                ) {
                                    saveToArchive()
                                }
                                .disabled(savedToArchive)

                                Button { prepareShare() } label: {
                                    Label("共有", systemImage: "square.and.arrow.up")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.horizontal)
                    }

                    if !session.ocrText.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("OCR テキスト", systemImage: "text.alignleft")
                                .font(.headline)
                                .padding(.horizontal)
                            ScrollView {
                                Text(session.ocrText)
                                    .font(.system(size: 12, design: .monospaced))
                                    .padding()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .frame(maxHeight: 200)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .padding(.horizontal)
                        }
                    }

                    if let err = errorMessage {
                        Text(err).font(.caption).foregroundStyle(.red).padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle(session.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        currentSession = session
                        dismiss()
                    } label: {
                        Label("このセッションで撮影", systemImage: "camera")
                            .font(.caption)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheetView(activityItems: shareItems)
        }
    }

    private func createPDF() async {
        guard !images.isEmpty else { return }
        isCreatingPDF = true
        errorMessage = nil
        do {
            let safeName = session.title
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: " ", with: "_")
            let filename = try VisionService.savePDF(from: images, filename: safeName)
            session.pdfFilename = filename
        } catch {
            errorMessage = error.localizedDescription
        }
        isCreatingPDF = false
    }

    private func runBatchOCR() async {
        guard !images.isEmpty else { return }
        isOCRing = true
        errorMessage = nil
        ocrProgress = (0, images.count)
        session.ocrText = await VisionService.ocrBatch(images: images) { done, total in
            Task { @MainActor in ocrProgress = (done, total) }
        }
        isOCRing = false
    }

    private func saveToArchive() {
        let item = ArchiveItem(title: session.title, type: .primary)
        if let pdfFn = session.pdfFilename { item.fileURL = pdfFn }
        if !session.ocrText.isEmpty { item.notes = String(session.ocrText.prefix(1000)) }
        context.insert(item)
        savedToArchive = true

        if !session.ocrText.isEmpty {
            let txtFn = (session.pdfFilename?.replacingOccurrences(of: ".pdf", with: "") ?? session.title) + "_ocr.txt"
            let url = FileService.archiveDir.appendingPathComponent(txtFn)
            try? session.ocrText.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    private func prepareShare() {
        var items: [Any] = []
        if let fn = session.pdfFilename { items.append(FileService.archiveURL(for: fn)) }
        if !session.ocrText.isEmpty { items.append(session.ocrText) }
        shareItems = items
        showShareSheet = true
    }
}

// MARK: - Action Button

struct ActionButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.12))
                        .frame(width: 40, height: 40)
                    if isLoading {
                        ProgressView().tint(color).scaleEffect(0.9)
                    } else {
                        Image(systemName: icon)
                            .foregroundStyle(color)
                            .font(.system(size: 18, weight: .medium))
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(12)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.04), radius: 4, y: 1)
        }
        .disabled(isLoading)
        .buttonStyle(.plain)
    }
}

// MARK: - Share Sheet

struct ShareSheetView: UIViewControllerRepresentable {
    let activityItems: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: - DocScan Sheet Item

struct DocScanSheetItem: Identifiable {
    let id: UUID
    let scanResult: VisionService.DocumentScanResult
}

// MARK: - Document Scan Result View

struct DocumentScanResultView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let item: DocScanSheetItem

    @State private var showOriginal = false
    @State private var isOCRing = false
    @State private var ocrText = ""
    @State private var saveTarget: DocSaveTarget = .archive

    enum DocSaveTarget: String, CaseIterable {
        case archive = "保管庫に保存"
        case memo    = "メモとして保存"
        case copy    = "コピー"
    }

    var displayImage: UIImage {
        showOriginal ? item.scanResult.original : item.scanResult.processed
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: displayImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 420)
                        .background(Color.black)
                        .cornerRadius(10)
                        .padding(.horizontal)
                        .padding(.top, 12)

                    if item.scanResult.detectedRect {
                        Label("書類を検出", systemImage: "checkmark.seal.fill")
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Color.green.opacity(0.85))
                            .clipShape(Capsule())
                            .padding(.top, 20)
                            .padding(.trailing, 28)
                    }
                }

                Toggle(isOn: $showOriginal) {
                    Text(showOriginal ? "元の写真を表示中" : "スキャン処理済みを表示中")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .toggleStyle(.button)
                .controlSize(.small)
                .padding(.top, 8)

                Divider().padding(.top, 10)

                VStack(spacing: 10) {
                    ActionButton(
                        title: ocrText.isEmpty ? "テキストを読み取る（OCR）" : "OCR 完了 ✓",
                        subtitle: ocrText.isEmpty ? "書類の文字を自動認識します" : String(ocrText.prefix(60)) + "…",
                        icon: "text.viewfinder",
                        color: Color.skIndigo,
                        isLoading: isOCRing
                    ) {
                        Task { await runOCR() }
                    }
                    .disabled(!ocrText.isEmpty)

                    Picker("", selection: $saveTarget) {
                        ForEach(DocSaveTarget.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    Button { save() } label: {
                        Text(saveTarget.rawValue).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.skIndigo)
                }
                .padding(.horizontal)
                .padding(.top, 10)

                Spacer()
            }
            .navigationTitle("スキャン結果")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }

    private func runOCR() async {
        isOCRing = true
        ocrText = (try? await VisionService.recognizeText(in: item.scanResult.processed)) ?? ""
        isOCRing = false
    }

    private func save() {
        let img = item.scanResult.processed
        switch saveTarget {
        case .archive:
            let archiveItem = ArchiveItem(
                title: "スキャン \(Date().formatted(date: .abbreviated, time: .shortened))",
                type: .primary)
            if let fn = try? FileService.saveImage(img) { archiveItem.fileURL = fn }
            if !ocrText.isEmpty { archiveItem.notes = String(ocrText.prefix(1000)) }
            context.insert(archiveItem)
        case .memo:
            let memo = Memo(
                title: "スキャン \(Date().formatted(date: .abbreviated, time: .shortened))",
                content: ocrText.isEmpty ? "（画像のみ）" : ocrText)
            context.insert(memo)
        case .copy:
            UIPasteboard.general.string = ocrText
        }
        dismiss()
    }
}

// MARK: - Camera Preview

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> _PreviewView {
        let view = _PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        if let connection = view.previewLayer.connection,
           connection.isVideoRotationAngleSupported(0) {
            connection.videoRotationAngle = 0
        }
        return view
    }

    func updateUIView(_ view: _PreviewView, context: Context) {}
}

final class _PreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}

// MARK: - OCR Result

struct OCRResult: Identifiable {
    let id: UUID
    let image: UIImage
    let text: String
}

struct OCRResultView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let result: OCRResult
    @State private var editableText: String
    @State private var saveTarget: SaveTarget = .memo

    enum SaveTarget: String, CaseIterable {
        case memo    = "メモとして保存"
        case archive = "保管庫に追加"
        case copy    = "クリップボード"
    }

    init(result: OCRResult) {
        self.result = result
        _editableText = State(initialValue: result.text)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Image(uiImage: result.image)
                    .resizable().scaledToFit().frame(maxHeight: 160)
                    .cornerRadius(8).padding()

                Divider()
                TextEditor(text: $editableText)
                    .font(.body).padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Divider()

                Picker("", selection: $saveTarget) {
                    ForEach(SaveTarget.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented).padding()

                Button { save() } label: {
                    Text(saveTarget.rawValue).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.skIndigo)
                .padding(.horizontal).padding(.bottom)
            }
            .navigationTitle("OCR 結果")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }

    private func save() {
        switch saveTarget {
        case .memo:
            let m = Memo(
                title: "スキャン \(Date().formatted(date: .abbreviated, time: .shortened))",
                content: editableText)
            context.insert(m)
        case .archive:
            let item = ArchiveItem(
                title: "スキャン \(Date().formatted(date: .abbreviated, time: .shortened))",
                type: .primary)
            item.notes = editableText
            if let fn = try? FileService.saveImage(result.image) { item.fileURL = fn }
            context.insert(item)
        case .copy:
            UIPasteboard.general.string = editableText
        }
        dismiss()
    }
}
