-- =====================================================================
-- 03_truy_van_phan_tich.sql
-- Mục đích: bộ 10 truy vấn phân tích phục vụ các câu hỏi nghiệp vụ của đồ án.
-- Bảng sử dụng: fact_sales, fact_returns, dim_date, dim_customer, dim_product,
--               customer_segment, churn_dataset, churn_score.
-- =====================================================================


-- Q1. Các chỉ số KPI tổng quan toàn kỳ
-- Lưu ý: chỉ tiêu số khách chỉ đếm khách định danh (loại mã Unknown = 0), còn doanh thu và số hóa đơn tính trên toàn bộ giao dịch bán.
SELECT ROUND(SUM(revenue))                                  AS doanh_thu,
       COUNT(DISTINCT invoice_no)                           AS so_hoa_don,
       COUNT(DISTINCT NULLIF(customer_key, 0))              AS so_khach,
       ROUND(SUM(revenue) / COUNT(DISTINCT invoice_no))     AS gia_tri_hoa_don_tb
FROM fact_sales;
-- Ghi nhận: tổng doanh thu đạt 19253781 (~19.25 triệu) trên 39393 hóa đơn từ 5851 khách định danh, giá trị đơn trung bình đạt 489.


-- Q2. Doanh thu và số hóa đơn theo quý và nhóm thị trường (UK / Export / Unknown)
-- Lưu ý: 2009-Q4 chỉ có tháng 12 và 2011-Q4 chỉ đến ngày 09/12 nên không so sánh trực tiếp với các quý đủ.
SELECT d.year_quarter,
       c.country_group,
       COUNT(DISTINCT f.invoice_no) AS so_hoa_don,
       ROUND(SUM(f.revenue))        AS doanh_thu
FROM fact_sales f
JOIN dim_date     d ON f.order_date   = d.full_date
JOIN dim_customer c ON f.customer_key = c.customer_key
GROUP BY d.year_quarter, c.country_group
ORDER BY d.year_quarter, c.country_group;
-- Ghi nhận: doanh thu mang tính mùa vụ rõ rệt với đỉnh rơi vào Q4 (riêng 2010-Q4 đạt ~3.28 triệu); lũy kế toàn kỳ, nhóm UK đóng góp ~13.91 triệu, Export ~2.76 triệu và Unknown ~2.58 triệu.


-- Q3. Top 5 quốc gia theo doanh thu và tỷ trọng đóng góp
WITH nuoc AS (
    SELECT country,
           SUM(revenue) AS doanh_thu,
           100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER () AS pct
    FROM fact_sales
    GROUP BY country
)
SELECT country, ROUND(doanh_thu) AS doanh_thu, ROUND(pct, 1) AS pct_tong
FROM nuoc
ORDER BY doanh_thu DESC
LIMIT 5;
-- Ghi nhận: United Kingdom chiếm 85.3% tổng doanh thu (~16.42 triệu); thị trường xuất khẩu nhỏ và phân tán, dẫn đầu là EIRE (3.2%) và Netherlands (2.9%).


-- Q4. Top 10 sản phẩm có doanh thu cao nhất
SELECT p.stock_code, p.description,
       ROUND(SUM(f.revenue)) AS doanh_thu,
       SUM(f.quantity)       AS so_luong
FROM fact_sales f
JOIN dim_product p ON f.stock_code = p.stock_code
GROUP BY p.stock_code, p.description
ORDER BY doanh_thu DESC
LIMIT 10;
-- Ghi nhận: dẫn đầu là REGENCY CAKESTAND 3 TIER (mã 22423, doanh thu 328434 từ 26288 đơn vị) và WHITE HANGING HEART T-LIGHT HOLDER (mã 85123A, doanh thu 258798 từ 93791 đơn vị).


-- Q5. Doanh thu theo tháng và tốc độ tăng trưởng so với tháng liền trước (MoM)
-- Lưu ý: tháng 12/2011 chỉ có 9 ngày dữ liệu nên mức giảm tháng cuối không phản ánh cả tháng.
WITH thang AS (
    SELECT d.year_month, SUM(f.revenue) AS doanh_thu
    FROM fact_sales f
    JOIN dim_date d ON f.order_date = d.full_date
    GROUP BY d.year_month
),
so_sanh AS (
    SELECT year_month, doanh_thu,
           LAG(doanh_thu) OVER (ORDER BY year_month) AS thang_truoc
    FROM thang
)
SELECT year_month,
       ROUND(doanh_thu)  AS doanh_thu,
       ROUND(thang_truoc) AS thang_truoc,
       ROUND(100.0 * (doanh_thu - thang_truoc) / thang_truoc, 1) AS tang_truong_pct
FROM so_sanh
ORDER BY year_month;
-- Ghi nhận: doanh thu thường chùng xuống đầu năm sau cao điểm lễ cuối năm (01/2010 giảm 23.0% so với 12/2009), phục hồi mạnh vào tháng 3 (+41.6% năm 2010) và tăng dần về quý 4.


-- Q6. Tỷ lệ giá trị hoàn / hủy hàng theo tháng
-- Lưu ý: tổng hợp từng bảng theo tháng trước khi JOIN để tránh nhân bản doanh thu; return_value mang dấu âm nên lấy trị tuyệt đối.
WITH ban AS (
    SELECT d.year_month, SUM(f.revenue) AS doanh_thu
    FROM fact_sales f
    JOIN dim_date d ON f.order_date = d.full_date
    GROUP BY d.year_month
),
hoan AS (
    SELECT d.year_month, ABS(SUM(r.return_value)) AS gia_tri_hoan
    FROM fact_returns r
    JOIN dim_date d ON r.order_date = d.full_date
    GROUP BY d.year_month
)
SELECT b.year_month,
       ROUND(b.doanh_thu)                                  AS doanh_thu,
       ROUND(COALESCE(h.gia_tri_hoan, 0))                  AS gia_tri_hoan,
       ROUND(100.0 * COALESCE(h.gia_tri_hoan, 0) / b.doanh_thu, 1) AS ty_le_hoan_pct
FROM ban b
LEFT JOIN hoan h ON b.year_month = h.year_month
ORDER BY b.year_month;
-- Ghi nhận: tỷ lệ hoàn/hủy duy trì ổn định quanh mức 1.1%–2.6% trong hầu hết 25 tháng, riêng hai tháng tăng đột biến là 04/2011 (6.2%, giá trị hoàn 31614) và 05/2010 (4.2%, giá trị hoàn 26868).


-- Q7. Quy mô khách hàng và tỷ trọng doanh thu 12 tháng theo phân khúc RFM
-- Lưu ý: lọc is_latest để tránh đếm trùng khách qua nhiều kỳ chụp.
SELECT segment,
       COUNT(*) AS so_khach,
       ROUND(CAST(100.0 * SUM(monetary)
                  / (SELECT SUM(monetary) FROM customer_segment WHERE is_latest) AS NUMERIC), 1) AS pct_doanh_thu,
       ROUND(AVG(recency)) AS recency_tb
FROM customer_segment
WHERE is_latest
GROUP BY segment
ORDER BY pct_doanh_thu DESC;
-- Ghi nhận: nhóm VIP gồm 687 khách (~16.1% tập khách 12 tháng, ~11.7% tổng khách định danh, Recency TB 10 ngày) nhưng tạo ra 63.9% doanh thu; nhóm Trung thành đóng góp thêm 24.5%.


-- Q8. Tỷ lệ rời bỏ (churn) theo các mốc ngày cutoff
-- Lưu ý: loại ngày cutoff cuối chưa đủ cửa sổ quan sát (nhãn NULL); churn_180 <= churn_90 vì khách không mua suốt 180 ngày chắc chắn cũng không mua trong 90 ngày đầu.
SELECT cutoff_date,
       COUNT(*)                                       AS so_khach,
       ROUND(CAST(100.0 * AVG(churn_90)  AS NUMERIC), 1) AS churn_90_pct,
       ROUND(CAST(100.0 * AVG(churn_180) AS NUMERIC), 1) AS churn_180_pct
FROM churn_dataset
WHERE churn_90 IS NOT NULL
GROUP BY cutoff_date
ORDER BY cutoff_date;
-- Ghi nhận: tỷ lệ rời bỏ biến động rõ theo mùa vụ, churn_90 dao động 39.9%–69.0% và churn_180 dao động 27.6%–53.5% (cùng đạt đỉnh ở mốc 2010-12-09 ngay sau cao điểm lễ cuối năm); riêng mốc 2011-09-09 chưa có nhãn churn_180 (NULL) do chưa đủ 180 ngày quan sát.


-- Q9. Top 5 khách hàng đứng đầu danh sách 500 khách ưu tiên chăm sóc
-- Lưu ý: danh sách xét khách có xác suất rời bỏ >= 50%, xếp hạng theo điểm ưu tiên (= xác suất rời bỏ * doanh thu 12 tháng).
SELECT xep_hang, customer_id, segment,
       ROUND(CAST(xac_suat_roi_bo AS NUMERIC), 2) AS xac_suat,
       ROUND(gia_tri_12_thang)                    AS gia_tri
FROM churn_score
WHERE trong_top500
ORDER BY xep_hang
LIMIT 5;
-- Ghi nhận: đứng đầu là khách 15749 thuộc nhóm Trung thành (xác suất rời bỏ 0.62, giá trị 12 tháng đạt 44534), tiếp theo là khách 12590 (xác suất 0.83, giá trị 9341).


-- Q10. Cơ cấu danh sách 500 khách ưu tiên chăm sóc theo phân khúc
SELECT segment, COUNT(*) AS so_khach_trong_top500
FROM churn_score
WHERE trong_top500
GROUP BY segment
ORDER BY so_khach_trong_top500 DESC;
-- Ghi nhận: khách cần ưu tiên giữ chân tập trung ở nhóm Trung thành (245 khách) và Ngủ đông (168 khách), tiếp đến là Tiềm năng (80 khách) và chỉ có 7 khách VIP.
