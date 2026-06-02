# ScholarKit 要件定義書

**対象ユーザー:** 社会科学系大学院生（修士〜博士・投稿論文・就活・資格）  
**プラットフォーム:** iOS 17.0+（SwiftUI + SwiftData）  
**AI バックエンド:** Claude API（anthropic.com）  
**データ保存:** ローカル（SwiftData + Documents/Archive/）※将来 iCloud 対応

---

## 1. 機能要件

### 1-1. 保管庫（Archive）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| A01 | 資料の登録（タイトル・著者・発行年・種別・タグ） | P0 | ✅ done |
| A02 | PDF/画像ファイルのインポート（Files app） | P0 | ✅ done |
| A03 | PDF プレビュー（PDFKit） | P0 | ✅ done |
| A04 | 種別フィルター（先行研究/一次資料/データ/新聞/その他） | P0 | ✅ done |
| A05 | 全文テキスト検索 | P1 | 🔲 todo |
| A06 | AI によるファイルリネーム提案 → 実適用 | P1 | ✅ done |
| A07 | 資料から年表イベント抽出（Claude API） | P1 | 🔲 todo（ArchiveDetail から呼び出し） |
| A08 | 資料の共有・エクスポート（ShareSheet） | P2 | 🔲 todo |
| A09 | 複数資料の一括操作（選択削除・タグ付け） | P2 | 🔲 todo |

### 1-2. タスク・スケジュール（Tasks）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| T01 | 研究プロジェクト管理（種別: 修士/博士/投稿/etc） | P0 | ✅ done |
| T02 | タスク CRUD（優先度・期限・ステータス） | P0 | ✅ done |
| T03 | 期限のローカル通知（1日前・当日）| P1 | 🔲 todo |
| T04 | ガントチャート的な進捗表示 | P2 | 🔲 todo |
| T05 | タスクを Google Calendar / 標準カレンダーにエクスポート | P1 | ✅ done（EventKit） |

### 1-3. メモ・ボイスメモ（Memo / Voice）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| M01 | テキストメモ CRUD（タイトル・本文・タグ・ピン留め） | P0 | ✅ done |
| M02 | ボイスメモ録音 + リアルタイム書き起こし（SFSpeechRecognizer） | P0 | ✅ done |
| M03 | 録音済みファイルの文字起こし（バッチ処理） | P1 | ✅ done（SpeechService.transcribeFile） |
| M04 | メモの ShareSheet エクスポート（テキスト） | P1 | 🔲 todo |
| M05 | メモから年表イベント抽出（Claude API） | P2 | 🔲 todo |

### 1-4. カメラ（Camera）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| C01 | 手動撮影（無音） | P0 | ✅ done |
| C02 | インターバル撮影（可変秒） | P0 | ✅ done |
| C03 | 書籍スキャン OCR（Vision + 結果編集） | P0 | ✅ done |
| C04 | OCR 結果 → メモ/保管庫に保存 | P0 | ✅ done |
| C05 | 撮影ギャラリー → 一括保存/共有 | P2 | 🔲 todo |

### 1-5. 本棚（Bookshelf）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| B01 | 書籍 CRUD（タイトル・著者・ISBN・場所） | P0 | ✅ done |
| B02 | 本棚写真 → Claude Vision で書籍リスト自動抽出 | P1 | ✅ done |
| B03 | ISBN バーコードスキャン（AVFoundation） | P2 | 🔲 todo |
| B04 | 書籍から Google Books / NDL メタデータ取得 | P2 | 🔲 todo |

### 1-6. 年表・人物整理（Timeline）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| TL01 | 年表イベント CRUD | P0 | ✅ done |
| TL02 | テキストから Claude API で自動抽出 | P0 | ✅ done |
| TL03 | カテゴリーフィルター | P0 | ✅ done |
| TL04 | 人物管理 CRUD | P0 | ✅ done |
| TL05 | イベント ↔ 人物の関連付け UI | P1 | 🔲 todo |
| TL06 | 年表の PDF/テキストエクスポート | P1 | 🔲 todo |

### 1-7. 図書館ブラウザ（Library Browser）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| LB01 | WKWebView インブラウザ | P0 | ✅ done |
| LB02 | デフォルト URL 設定保存 | P0 | ✅ done |
| LB03 | 閲覧履歴・ブックマーク | P2 | 🔲 todo |

### 1-8. カレンダー（Calendar）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| CAL01 | 月次カレンダー表示（自作グリッド） | P0 | ✅ done |
| CAL02 | タスク締切の可視化（ドット） | P0 | ✅ done |
| CAL03 | 標準カレンダーへのエクスポート | P1 | ✅ done |

### 1-9. サポート（Support）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| S01 | Claude API チャット（資格/就活/添削/なんでも） | P0 | ✅ done |
| S02 | モード別システムプロンプト切替 | P0 | ✅ done |
| S03 | チャット履歴保存（SwiftData） | P1 | 🔲 todo |

### 1-10. 設定（Settings）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| ST01 | Claude API キー管理 | P0 | ✅ done |
| ST02 | 図書館 URL・名称設定 | P0 | ✅ done |
| ST03 | カラーモード切替（システム/ライト/ダーク） | P1 | ✅ done |
| ST04 | 保管庫ファイル一覧 | P1 | ✅ done |
| ST05 | 全データ削除 | P2 | ✅ done |
| ST06 | iCloud 同期（将来対応） | P3 | 🔲 todo |

### 1-11. 全文検索（Global Search）
| ID | 機能 | 優先度 | 状態 |
|----|------|--------|------|
| GS01 | 全エンティティ横断検索（保管庫/メモ/本棚/年表/タスク） | P1 | 🔲 todo |
| GS02 | 結果タップで対応画面へ遷移 | P1 | 🔲 todo |

---

## 2. 非機能要件

| 項目 | 要件 |
|------|------|
| パフォーマンス | SwiftData クエリは 100ms 以内、Claude API は非同期（プログレス表示） |
| ストレージ | PDF は Documents/Archive/ に保存、最大容量の警告は設けない |
| セキュリティ | API キーは Keychain 保存。旧 UserDefaults 値は初回読込時に Keychain へ移行 |
| アクセシビリティ | Dynamic Type 対応・VoiceOver ラベル（P2） |
| オフライン | 基本操作（CRUD/閲覧）はオフラインで動作、AI 機能はネット必須 |
| エラーハンドリング | API エラー・ファイル IO エラーはユーザーに分かりやすく表示 |

---

## 3. データモデル（SwiftData）

```
ArchiveItem      id, title, type, fileURL, author, publishedYear, tags[], notes, createdAt
ResearchProject  id, title, type, deadline?, notes, colorHex, tasks[]
ResearchTask     id, title, status, priority, deadline?, notes, project→, createdAt
Memo             id, title, content, tags[], isPinned, createdAt, updatedAt
VoiceMemoItem    id, title, transcript, audioFilename, duration, createdAt
Book             id, title, author, publisher, year, isbn, location, notes, coverImageFilename?, addedAt
TimelineEvent    id, year, month?, day?, title, detail, sourceTitle, category, persons[], createdAt
HistoricalPerson id, name, birthYear?, deathYear?, role, notes, relatedEvents[], createdAt
ChatMessage      id, role, content, mode, createdAt         ← 未実装（S03）
```

---

## 4. スプリント計画

### Sprint 1（完了）
- 全機能スケルトン + SwiftData モデル定義
- PDF インポート・プレビュー
- OCR スキャン
- 設定画面

### Sprint 2（現在）
優先度 P1 の未実装機能を実装する。

| タスク | 担当 |
|--------|------|
| GS01/02 全文検索 `GlobalSearchView.swift` | dev-agent |
| T03 期限ローカル通知 `NotificationService.swift` | dev-agent |
| M04/A08 ShareSheet エクスポート | dev-agent |
| A07 保管庫 → 年表連携ボタン | dev-agent |
| S03 サポートチャット履歴保存 | dev-agent |

### Sprint 3（予定）
- B03 ISBN バーコードスキャン
- TL05 イベント ↔ 人物関連付け UI
- TL06 年表エクスポート
- LB03 ブックマーク
- ST06 iCloud 同期

---

## 5. ファイル構成

```
ScholarKit/
├── App/
│   ├── ScholarKitApp.swift        ← ModelContainer, アプリエントリー
│   └── ContentView.swift          ← TabView(5タブ) + 設定シート
├── Features/
│   ├── Archive/
│   │   ├── ArchiveView.swift      ← リスト・フィルター・PDFインポート
│   │   └── ArchiveDetailView.swift← 詳細・PDFプレビュー・AIリネーム
│   ├── Tasks/
│   │   └── TasksView.swift        ← プロジェクト×タスク一覧
│   ├── Memo/
│   │   ├── MemoListView.swift
│   │   └── MemoEditorView.swift
│   ├── Camera/
│   │   └── CameraView.swift       ← 手動・インターバル・OCRスキャン
│   ├── Voice/
│   │   └── VoiceMemoView.swift    ← 録音・書き起こし・一覧
│   ├── Rename/
│   │   └── RenameView.swift       ← AI提案・適用
│   ├── Bookshelf/
│   │   └── BookshelfView.swift    ← グリッド・写真解析
│   ├── Library/
│   │   └── LibraryBrowserView.swift
│   ├── Timeline/
│   │   ├── TimelineView.swift
│   │   └── PersonListView.swift
│   ├── Calendar/
│   │   └── ResearchCalendarView.swift
│   └── Support/
│       ├── SupportView.swift
│       └── SettingsView.swift
├── Models/
│   ├── ArchiveItem.swift
│   ├── ResearchProject.swift
│   ├── ResearchTask.swift
│   ├── Memo.swift                 ← Memo + VoiceMemoItem
│   ├── Book.swift
│   └── TimelineEvent.swift        ← TimelineEvent + HistoricalPerson
├── Services/
│   ├── ClaudeService.swift        ← API ラッパー
│   ├── SpeechService.swift        ← SFSpeechRecognizer
│   ├── CameraService.swift        ← AVFoundation
│   ├── VisionService.swift        ← OCR + PDF サムネイル
│   └── FileService.swift          ← ファイルコピー・リネーム
└── Resources/
    └── Assets.xcassets/
```

---

## 6. 既知の制限・TODO

- API キーは Keychain 保存。旧 UserDefaults 値がある場合は初回読込時に移行する
- カメラは実機のみ（シミュレーターでは CameraService がフォールバック不要）
- `AVCaptureSession.startRunning()` を `Task.detached` で呼んでいるため Swift 6 モードでは警告（Swift 5 言語モードで回避中）
- PDF テキスト抽出は PDFKit の `.string` を使用（画像 PDF は Vision OCR が必要）
