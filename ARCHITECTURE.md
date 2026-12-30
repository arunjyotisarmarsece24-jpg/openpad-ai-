# OpenPad AI — Architecture & Competitive Edge

## 1. Data Model (Vector-First)
Everything on a page is stored as structured vector objects so features like **circling**, **paperclip anchoring**, and **font-switching** work cleanly:
- **`InkStroke`**: List of `Offset` points + color + stroke width + timestamp + bounding box (`Rect`).
- **`WordCluster`**: A group of strokes recognized as a word (with `recognizedText` and `bounds`).
- **`PaperclipAttachment`**: Anchored to a `WordCluster` (or `Rect`), holding:
  - `noteText`: Short hidden note
  - `aiQuery` / `aiSummary`: Saved AI explanation or search link
  - `isExpanded`: Always `false` by default; toggles `true` only when the user taps the word or paperclip icon.

## 2. Circle-to-Action Geometry (`lib/utils/circle_detector.dart`)
When the user enables **Circle Mode** (or draws a closed loop):
1. Check if `startPoint` and `endPoint` are within a threshold distance (e.g., `< 48 px`).
2. Compute the bounding box (`Rect`) of the drawn loop.
3. Find all `InkStroke`s whose bounding boxes intersect or lie inside that loop.
4. Instead of saving the loop as permanent ink, highlight the enclosed strokes and open the **Circle Action Pill**:
   - **Search with AI**
   - **Add Paperclip Note**

## 3. Ethical Ad-Based Monetization (Free Forever Model)
Most competitors (GoodNotes, Notability, Nebo) lock core features behind $10–$30/year subscriptions.
To win users while still earning revenue from ads:
- **Never show pop-up ads while writing.**
- **Library Banner:** A clean, collapsible banner ad on the Notebook List / Home screen.
- **Rewarded Video for Cloud AI:** Offline handwriting recognition & local paperclip notes are 100% free with zero ads. If a user wants heavy Cloud AI (deep explanations, study flashcards, or multi-page cleanup), they can watch a short optional rewarded ad for free AI credits.

## 4. Roadmap to Beat Competitors
- [x] **Phase 1 (Included here):** Vector canvas, Circle-to-Action, Hidden Paperclip Sticker + AI Link popover, Print Mode font switcher, Ad banner placeholder.
- [ ] **Phase 2:** Add `google_mlkit_digital_ink` for offline stroke-to-text recognition + `pdf` / `printing` for A4/Letter PDF export.
- [ ] **Phase 3:** Add Apple PencilKit bridge (iOS) / `perfect_freehand` pressure curves + SQLite (`drift`) local persistence.
- [ ] **Phase 4:** Optional free Google Drive / iCloud backup + Rewarded Ad Cloud AI backend (Gemini API).
