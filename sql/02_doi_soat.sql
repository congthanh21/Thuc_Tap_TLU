-- =====================================================================
-- 02_doi_soat.sql
-- Mục đích: đối soát dữ liệu sau khi nạp kho dữ liệu (số dòng, tổng doanh thu,
--           toàn vẹn khóa ngoại, giá trị NULL và đối chiếu với bảng staging).
-- Số liệu đối chuẩn lấy theo tập dữ liệu Online Retail II sau bước làm sạch ở notebook 02.
-- =====================================================================

-- 1. Số dòng của 5 bảng trong mô hình sao
SELECT 'fact_sales' AS bang, COUNT(*) AS so_dong FROM fact_sales
UNION ALL SELECT 'fact_returns', COUNT(*) FROM fact_returns
UNION ALL SELECT 'dim_customer', COUNT(*) FROM dim_customer
UNION ALL SELECT 'dim_product',  COUNT(*) FROM dim_product
UNION ALL SELECT 'dim_date',     COUNT(*) FROM dim_date;
-- Kết quả đối soát:
--   fact_sales   | 1001883
--   fact_returns | 16583
--   dim_customer | 5875
--   dim_product  | 4717
--   dim_date     | 739

-- 2. Tổng doanh thu, số hóa đơn và số khách định danh (loại trừ khách Unknown có mã = 0)
SELECT ROUND(SUM(revenue))                     AS doanh_thu,
       COUNT(DISTINCT invoice_no)              AS so_hoa_don,
       COUNT(DISTINCT NULLIF(customer_key, 0)) AS so_khach
FROM fact_sales;
-- Kết quả đối soát:
--   doanh_thu | so_hoa_don | so_khach
--   19253781  | 39393      | 5851

-- 3. Đối soát số dòng với bảng staging_retail (dữ liệu thô ban đầu)
--    Chênh lệch do bước làm sạch đã loại dòng trùng, đơn giá <= 0, mã phi sản phẩm,
--    cặp mua-hủy và tách riêng đơn hoàn/hủy (nhật ký chi tiết lưu tại bảng etl_audit).
SELECT (SELECT COUNT(*) FROM staging_retail) AS dong_staging,
       (SELECT COUNT(*) FROM fact_sales)     AS dong_fact_sales,
       (SELECT COUNT(*) FROM fact_returns)   AS dong_fact_returns;
-- Kết quả đối soát:
--   dong_staging | dong_fact_sales | dong_fact_returns
--   1067371      | 1001883         | 16583

-- 4. Kiểm tra khóa mồ côi giữa fact_sales và dim_customer
SELECT COUNT(*) AS dong_mo_coi
FROM fact_sales f
LEFT JOIN dim_customer c ON f.customer_key = c.customer_key
WHERE c.customer_key IS NULL;
-- Kết quả đối soát: 0

-- 5. Quy mô giao dịch của nhóm khách Unknown (customer_key = 0)
--    Nhóm này được giữ lại cho phân tích doanh thu/sản phẩm nhưng loại khỏi phân khúc và mô hình churn.
SELECT COUNT(*) AS so_dong, ROUND(SUM(revenue)) AS doanh_thu
FROM fact_sales
WHERE customer_key = 0;
-- Kết quả đối soát:
--   so_dong | doanh_thu
--   226637  | 2574124

-- 6. Kiểm tra số giá trị NULL ở các bảng chiều
--    1 dòng NULL ở country là mã khách Unknown (0); 24 dòng NULL ở first_purchase_date gồm
--    mã Unknown và 23 khách chỉ phát sinh đơn hoàn/hủy trong kỳ dữ liệu.
SELECT 'dim_product.description' AS cot, SUM(CASE WHEN description IS NULL THEN 1 ELSE 0 END) AS so_null FROM dim_product
UNION ALL SELECT 'dim_customer.country', SUM(CASE WHEN country IS NULL THEN 1 ELSE 0 END) FROM dim_customer
UNION ALL SELECT 'dim_customer.first_purchase_date', SUM(CASE WHEN first_purchase_date IS NULL THEN 1 ELSE 0 END) FROM dim_customer;
-- Kết quả đối soát:
--   dim_product.description          | 0
--   dim_customer.country             | 1
--   dim_customer.first_purchase_date | 24

-- 7. Số cặp (hóa đơn, sản phẩm) xuất hiện nhiều hơn một dòng trong fact_sales
--    Hợp lệ về nghiệp vụ: cùng một hóa đơn có thể tách nhiều dòng cho cùng mã hàng theo số lượng hoặc đơn giá khác nhau.
SELECT COUNT(*) AS so_cap_trung
FROM (SELECT invoice_no, stock_code
      FROM fact_sales
      GROUP BY invoice_no, stock_code
      HAVING COUNT(*) > 1) t;
-- Kết quả đối soát: 10896
