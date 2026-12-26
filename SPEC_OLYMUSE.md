# Quy cách Olymuse tự động quét & cập nhật Oliver's Research Graph

## 1. Phạm vi & Nguồn dữ liệu
- **Obsidian Vault (nguồn đọc)**: `C:\Users\Oliver\Downloads\_AI\Wordpress`
- **Script quét local**: `C:\Users\Oliver\Downloads\_AI\Olygrok\oliver-research-graph\scan_obsidian.ps1`
- **File CSV xuất ra**:
  - `C:\Users\Oliver\Downloads\_AI\Olygrok\oliver-research-graph\data\nodes.csv`
  - `C:\Users\Oliver\Downloads\_AI\Olygrok\oliver-research-graph\data\edges.csv`
- **Repo GitHub đích**: `https://github.com/oly-coder/oliver-research-graph` (branch `main`, thư mục `data/`)
- **Link web live (GitHub Pages)**: `https://oly-coder.github.io/oliver-research-graph/`

## 2. Quy tắc giữ chất lượng dữ liệu (bắt buộc)
1. **Bỏ file nội bộ**: không quét các file bắt đầu bằng `brief_`, `edit_`, `CONTINUATION` và bỏ qua `.obsidian`, `.trash`, `.git`.
2. **Gộp đa ngôn ngữ**: Việt – Anh – Pháp cùng một khái niệm tính chung vào 1 nút (không tách ngôn ngữ, không cần gắn `#tag`).
3. **Giữ đúng 4 trục lĩnh vực**:
   - `Architecture & Urbanism`
   - `History, Society & Journalism`
   - `Design & Visual`
   - `French & AI Tools`
4. **Chống loãng**: không thêm địa danh đứng lẻ (`Singapore`, `Lyon`...) hoặc tên app/tool lẻ; các tool AI gộp vào `AI & Automation`.
5. **Không sửa `index.html`**: chỉ cập nhật `data/nodes.csv`, `data/edges.csv` (và `scan_obsidian.ps1` khi có nút mới đã được Oliver duyệt).

## 3. Cơ chế Dynamic (tự phát hiện chủ đề mới)
- Mỗi lần chạy (định kỳ cuối tuần — tối Chủ nhật, hoặc khi Oliver gọi):
  1. Chạy `powershell -ExecutionPolicy Bypass -File "C:\Users\Oliver\Downloads\_AI\Olygrok\oliver-research-graph\scan_obsidian.ps1"` để cập nhật số liệu mentions & edges mới nhất.
  2. Kiểm tra danh sách các bài `.md` mới tạo/sửa kể từ lần cập nhật trước. Nếu phát hiện một **chủ đề nghiên cứu mới lặp lại ở >= 3 bài** mà chưa có trong `$concepts` của `scan_obsidian.ps1`, ghi chú lại để **đề xuất Oliver duyệt thêm nút mới** (không tự ý thêm từ rác).
  3. Đẩy 2 file `data/nodes.csv` và `data/edges.csv` mới lên branch `main` của `oly-coder/oliver-research-graph` (tự merge/commit, không cần chờ duyệt PR nếu chỉ cập nhật số liệu CSV).
  4. Báo ngắn gọn cho Oliver: số bài đã quét, tổng số nút/liên kết, top 3 chủ đề tăng mạnh nhất, và đề xuất nút mới (nếu có).