# Oliver's Research Graph

Interactive knowledge graph, kiểu Obsidian Graph View. Dữ liệu điều khiển bằng CSV.

- Mỗi nút là một keyword lấy từ `#tag`.
- Keyword được nhắc càng nhiều thì nút càng lớn.
- Đường nối thể hiện liên quan trong cùng lĩnh vực, hoặc xuất hiện chung trong một ghi chú.
- Kéo để di chuyển nút, cuộn để zoom, click một nút để xem chi tiết.

## Files

| File | Vai trò |
| --- | --- |
| `index.html` | Trang graph, chạy tĩnh, không cần build |
| `data/nodes.csv` | `id,label,domain,mentions,notes` |
| `data/edges.csv` | `source,target,domain,weight` |
| `scan_obsidian.py` | Quét Obsidian vault và ghi đè 2 file CSV |

## Cập nhật dữ liệu từ Obsidian / Update from the vault

1. Mở `scan_obsidian.py`, sửa `VAULT_DIR` thành đường dẫn vault Obsidian. `REPO_DIR` mặc định là thư mục chứa script.
2. Chạy:

```bash
python scan_obsidian.py
```

Script đọc `#tag` trong YAML frontmatter và trong nội dung, bỏ qua code block và mã màu hex. Tag dạng `#domain/keyword` lấy domain từ phần trước dấu `/`. Tag không có domain thì lấy tên thư mục cha. Sau đó script đếm số lần keyword xuất hiện thật trong toàn bộ file `.md` (hybrid).

3. Đẩy lên GitHub để trang live cập nhật:

```bash
python scan_obsidian.py --push
```

`--push` chạy `git add data`, `git commit`, rồi `git push`.

## Xem thử trên máy / Preview locally

Mở thư mục này bằng một static server, vì trình duyệt không đọc CSV qua `file://`:

```bash
python -m http.server 8000
```

Rồi mở `http://localhost:8000/`.

## Live

https://oly-coder.github.io/oliver-research-graph/
