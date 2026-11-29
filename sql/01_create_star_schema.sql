-- =====================================================================
-- 01_create_star_schema.sql
-- Mục đích: khởi tạo 5 bảng của mô hình sao (star schema) trên database Churn_Data.
-- Lưu ý: script chỉ tạo cấu trúc bảng; dữ liệu được nạp từ notebook 02 theo thứ tự
--        bảng chiều (dim_*) trước, bảng sự kiện (fact_*) sau.
-- CẢNH BÁO: các lệnh DROP TABLE ... CASCADE xóa toàn bộ bảng và dữ liệu cũ.
-- =====================================================================

-- 1. Xóa bảng cũ theo thứ tự bảng sự kiện trước, bảng chiều sau để tránh vướng khóa ngoại.
DROP TABLE IF EXISTS fact_returns CASCADE;
DROP TABLE IF EXISTS fact_sales   CASCADE;
DROP TABLE IF EXISTS dim_customer CASCADE;
DROP TABLE IF EXISTS dim_product  CASCADE;
DROP TABLE IF EXISTS dim_date     CASCADE;

-- 2. Các bảng chiều (Dimensions)

-- Chiều thời gian (1 dòng / ngày)
CREATE TABLE dim_date (
    full_date     DATE PRIMARY KEY,
    year_no       SMALLINT,
    quarter_no    SMALLINT,
    month_no      SMALLINT,
    month_name    TEXT,
    year_quarter  TEXT,          -- ví dụ 2011-Q1
    year_month    TEXT,          -- ví dụ 2011-03
    day_name      TEXT
);

-- Chiều sản phẩm (1 dòng / mã hàng)
CREATE TABLE dim_product (
    stock_code    TEXT PRIMARY KEY,
    description   TEXT
);

-- Chiều khách hàng (1 dòng / khách hàng)
CREATE TABLE dim_customer (
    customer_key         INTEGER PRIMARY KEY,   -- mã khách hàng gốc; 0 = Unknown (thiếu Customer ID)
    country              TEXT,
    country_group        TEXT,                  -- UK / Export / Unknown
    first_purchase_date  DATE
);

-- 3. Các bảng sự kiện (Facts - 1 dòng / mục hàng trên hóa đơn)

-- Giao dịch bán hàng hợp lệ
CREATE TABLE fact_sales (
    invoice_no    TEXT,
    order_date    DATE    REFERENCES dim_date (full_date),
    customer_key  INTEGER REFERENCES dim_customer (customer_key),
    stock_code    TEXT    REFERENCES dim_product (stock_code),
    country       TEXT,
    quantity      INTEGER,
    unit_price    NUMERIC(12,4),
    revenue       NUMERIC(14,4)            -- = quantity * unit_price
);

-- Giao dịch hoàn / hủy hàng (tách riêng khỏi doanh thu bán)
CREATE TABLE fact_returns (
    invoice_no    TEXT,
    order_date    DATE    REFERENCES dim_date (full_date),
    customer_key  INTEGER REFERENCES dim_customer (customer_key),
    stock_code    TEXT    REFERENCES dim_product (stock_code),
    country       TEXT,
    quantity      INTEGER,
    unit_price    NUMERIC(12,4),
    return_value  NUMERIC(14,4)            -- = quantity * unit_price (thường là số âm)
);

-- Các bảng phục vụ ETL và mô hình (staging_retail, etl_audit, customer_segment,
-- churn_dataset, churn_score) được khởi tạo trực tiếp khi ghi dữ liệu từ các notebook Python.
