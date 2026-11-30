# Phân khúc khách hàng và cảnh báo rời bỏ cho doanh nghiệp bán lẻ trực tuyến

Thực tập tốt nghiệp – Khoa Công nghệ Thông tin, Trường Đại học Thăng Long.
Sinh viên: Đào Công Thành (A48653, TE3602) · GVHD: Đinh Thị Thuý

## Giới thiệu
Phân tích hành vi khách hàng bán lẻ trực tuyến để phân khúc và cảnh báo sớm nguy cơ rời bỏ, tối ưu chi phí chăm sóc và giữ chân khách hàng.

Dữ liệu: **Online Retail II** (Chen, 2019).
- Nguồn gốc: [UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/502/online+retail+ii)
- Bản CSV dùng trong dự án: [Kaggle – Online Retail II UCI](https://www.kaggle.com/datasets/mashlyn/online-retail-ii-uci)

## Kết quả chính
- **Kho dữ liệu PostgreSQL (Star Schema):** gồm 1 bảng staging, 3 bảng chiều (`dim_*`) và 2 bảng sự kiện (`fact_*`); sau làm sạch còn **1.001.883** dòng bán hàng và **16.583** dòng hoàn/hủy.
- **Phân khúc khách hàng (RFM + K-Means, k = 4):** nhóm **VIP** chiếm khoảng **16%** tập khách 12 tháng nhưng đóng góp tới **64%** doanh thu.
- **Định nghĩa Churn:** khách không phát sinh đơn hàng trong **90 ngày** sau ngày cutoff (nhãn chính), kết hợp mốc **180 ngày** để đối chiếu.
- **Mô hình dự báo:** **Random Forest** và **Logistic Regression** đạt **AUC khoảng 0,76–0,78**, vượt trội hơn luật cơ sở theo Recency (~0,72); hiệu năng có dao động theo tính mùa vụ.
- **Danh sách hành động (Top 500):** lọc khách có xác suất rời bỏ **≥ 50%**, xếp hạng theo điểm ưu tiên (`xác suất rời bỏ × doanh thu 12 tháng`).
- **Dashboard Power BI:** hoàn thiện 3 trang trực quan hóa gồm *Tổng quan*, *Phân khúc* và *Danh sách rủi ro*.

## Cấu trúc
- `data/`: nơi đặt dữ liệu gốc (không đưa lên GitHub)
- `notebooks/`:
  - `01_eda.ipynb` (khám phá dữ liệu - EDA)
  - `02_clean_and_build_dw.ipynb` (làm sạch dữ liệu, xây dựng mô hình sao)
  - `03_rfm_segmentation.ipynb` (tính RFM, phân khúc khách hàng)
  - `04_churn_label_and_features.ipynb` (định nghĩa nhãn churn, tạo đặc trưng)
  - `05_model_training_evaluation.ipynb` (huấn luyện, đánh giá mô hình)
  - `06_scoring_top500.ipynb` (chấm điểm rủi ro, xuất top 500 khách ưu tiên)
- `sql/`:
  - `01_create_star_schema.sql` (tạo cấu trúc mô hình sao)
  - `02_doi_soat.sql` (đối soát chất lượng dữ liệu sau nạp)
  - `03_truy_van_phan_tich.sql` (10 truy vấn phân tích nghiệp vụ)
- `powerbi/`: `dashboard_churn.pbix` và ảnh chụp 3 trang 
- `outputs/`: `top500_khach_uu_tien.xlsx` (danh sách 500 khách)
- `docs/`: cơ sở lý thuyết, báo cáo thực tập 
- `requirements.txt`: thư viện cần cài

## Cách chạy 
Môi trường đã chạy: Python 3.12, PostgreSQL, pgAdmin 4, Power BI. 

```bash
git clone https://github.com/congthanh21/Thuc_Tap_TLU.git
cd Thuc_Tap_TLU
pip install -r requirements.txt
```
1. Tải `online_retail_II.csv` từ link Kaggle ở trên, đặt vào `data/`.
2. PostgreSQL: tạo database Churn_Data bằng pgAdmin 4, sau đó import tệp dữ liệu thô online_retail_II.csv vào bảng staging_retail.
3. Mở EDA: `jupyter lab notebooks/01_eda.ipynb`
4. Chạy tuần tự các file từ 02 đến 06 trong thư mục notebooks/. Dữ liệu đầu ra của bước trước sẽ được lưu vào PostgreSQL để làm đầu vào cho bước sau.
5. Các truy vấn phân tích: mở sql trong pgAdmin 4 (Query Tool), chạy từng truy vấn; mỗi truy vấn có kết quả mong đợi để đối chiếu. 
6. Dashboard: mở powerbi/dashboard_churn.pbix bằng Power BI Desktop (cần kết nối PostgreSQL local, database Churn_Data).

## Tiến độ
- [x] Tuần 5–7: môi trường, bảng staging, EDA
- [x] Tuần 8: làm sạch dữ liệu, mô hình sao
- [x] Tuần 9: phân khúc RFM, định nghĩa churn
- [x] Tuần 10: mô hình dự báo và baseline
- [x] Tuần 11–12: Dashboard Power BI, danh sách 500 khách, bộ truy vấn SQL có chú thích
- [ ] Tuần 13: đóng gói và hoàn thiện báo cáo
