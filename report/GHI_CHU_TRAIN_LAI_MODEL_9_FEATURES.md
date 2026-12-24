# Ghi chú Train lại Mô hình Dự báo Nhu cầu (9 Đặc trưng — Bỏ `ProductId`)

Tài liệu này lưu lại toàn bộ quy trình, tham số huấn luyện và kết quả đánh giá mới nhất để thuận tiện cập nhật báo cáo đồ án sau này.

## 1. Lý do train lại mô hình

- Ở phiên bản trước (10 đặc trưng), cột `ProductId` (`MaSP`) được đưa trực tiếp vào mô hình **PyTorch MLP** như một biến số liên tục, trong khi dữ liệu huấn luyện chỉ có 12 sản phẩm (`MaSP` từ `1..12`, `mean = 6.495`, `scale = 3.453`).
- Khi hệ thống mở rộng danh mục lên 213 sản phẩm (một số sản phẩm mới có `MaSP` lên đến `5396..5413` do `IDENTITY` SQL Server), chuẩn hóa `StandardScaler` biến `ProductId` thành z-score `≈ +1565.8`.
- Mạng **PyTorch MLP** (tuyến tính + ReLU) ngoại suy tuyến tính mạnh theo giá trị z-score này, gây ra dự báo bất thường (`~4.174 – 4.190 bó/ngày` cho các sản phẩm `MaSP = 5396..5413`, kéo tổng giá trị nhu cầu dự báo lên ~33 tỷ đồng).
- **Giải pháp:** Loại bỏ `ProductId` khỏi tập đặc trưng đầu vào (vì mã định danh không mang ý nghĩa thứ tự/tuyến tính), giữ lại **9 đặc trưng** mang ý nghĩa kinh tế, thời gian và lịch sử tiêu thụ thực tế.

---

## 2. Cấu hình dữ liệu & Huấn luyện

- **Tập dữ liệu:** 12 mặt hàng thực phẩm tươi sống Việt Nam × 365 ngày (`2025-01-01` → `2025-12-31`), đồng bộ danh mục cơ sở FreshGroceryDB.
- **Tổng số mẫu sau khi tạo Lag/Rolling (bỏ 7 ngày đầu):** `4.296` mẫu.
- **Chia tập theo thời gian (`TEMPORAL_80_20`):**
  - Tập Train (80%): **3.436 mẫu**
  - Tập Test/Val (20%): **860 mẫu**
- **Random Seed:** `42`
- **9 đặc trưng đầu vào (`FEATURE_COLS`):**
  1. `UnitPrice` (Đơn giá bán)
  2. `DayOfWeek` (Thứ trong tuần, `0 = Thứ 2 .. 6 = Chủ nhật`)
  3. `IsWeekend` (Cuối tuần, `0/1`)
  4. `Month` (Tháng, `1..12`)
  5. `DayOfMonth` (Ngày trong tháng, `1..31`)
  6. `Lag_1` (Sản lượng bán 1 ngày trước)
  7. `Lag_7` (Sản lượng bán 7 ngày trước)
  8. `Rolling_Mean_7` (Trung bình trượt 7 ngày trước đó)
  9. `Rolling_Std_7` (Độ lệch chuẩn trượt 7 ngày trước đó)
- **Chuẩn hóa đầu vào (cho PyTorch MLP):** `StandardScaler` fit trên `X_train`, lưu vào `backend/src/main/resources/models/scaler_params.json`.
- **Kiến trúc PyTorch MLP (`FreshGroceryMLP`):**
  - `Linear(9, 64) → BatchNorm1d(64) → ReLU → Dropout(0.2) → Linear(64, 32) → BatchNorm1d(32) → ReLU → Linear(32, 1)`
  - Optimizer: `AdamW(weight_decay=1e-4)`, Loss: `MSELoss`, Batch size: `32`, Max epochs: `200`, EarlyStopping `patience=20`.
- **Định dạng triển khai:** Xuất ONNX (`opset_version=14`, file đơn tự chứa weights — không còn cần file `.onnx.data` rời), dung lượng **14.273 bytes**.

---

## 3. Bảng so sánh hiệu năng 3 mô hình (9 đặc trưng)

| Mô hình | Best LR | MAE (đơn vị) | RMSE (đơn vị) | R² Score | WAPE (%) | Volume Acc (%) | Restock F1 (%) | Spoilage Risk Macro-F1 (%) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **XGBoost Regressor** | 0.10 | 2.7623 | 3.8504 | 0.9794 | 4.59% | 95.41% | 96.00% | 93.62% |
| **LightGBM Regressor** | 0.10 | 2.8106 | 3.9038 | 0.9788 | 4.67% | 95.33% | 95.87% | 93.15% |
| **PyTorch MLP (ONNX triển khai)** | 0.01 | 3.3905 | 4.4495 | 0.9724 | 5.63% | 94.37% | 94.39% | 92.63% |

*(Chi tiết đầy đủ từng trial và chỉ số Precision/Recall/Weighted-F1 được lưu tại `report/training_log_9features.json`.)*

---

## 4. So sánh trước và sau khi sửa trên sản phẩm có `MaSP` lớn

| Sản phẩm | `MaSP` | Trước khi sửa (10 features, có `ProductId`) | Sau khi sửa (9 features, bỏ `ProductId`) |
|---|---:|---:|---:|
| Sả cây tươi 300g | 5413 | 4.190,33 bó | ~28,86 bó |
| Bạc hà nấu canh chua | 5403 | 4.182,56 bó | ~28,86 bó |
| Xà lách lô lô xanh | 5397 | 4.176,60 bó | ~28,3x bó |
| Cần tây Đà Lạt | 5396 | 4.174,14 bó | ~27,67 bó |

---

## 5. Các file đã cập nhật đồng bộ

- `fresh_grocery_demand_forecasting.ipynb` (bỏ `ProductId` khỏi `FEATURE_COLS`, cập nhật index `Rolling_Mean_7` và vector thử nghiệm)
- `best_grocery_demand_model.onnx` & `backend/src/main/resources/models/best_grocery_demand_model.onnx` (model 9 features tự chứa weights)
- `backend/src/main/resources/models/scaler_params.json` (mean/scale 9 features + evaluation metrics mới)
- `backend/src/main/java/com/ctu/freshgrocery/service/impl/DemandForecastServiceImpl.java` (vector 9 đặc trưng, hỗ trợ file ONNX đơn không cần `.onnx.data`)
- `backend/src/test/java/com/ctu/freshgrocery/OnnxInferenceTest.java` (unit test 9 đặc trưng)
- `report/training_log_9features.json` (log đầy đủ các lần chạy và chỉ số đánh giá)
