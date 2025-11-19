CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    price NUMERIC,              -- Giá gốc
    discount_percent INT        -- Phần trăm giảm giá
);

-- Chèn dữ liệu mẫu
INSERT INTO products (name, price, discount_percent) VALUES
('Áo thun cơ bản', 500.00, 10),      -- ID 1: Giảm 10%
('Quần jean cao cấp', 1200.00, 60),  -- ID 2: Giảm 60% (Sẽ bị giới hạn còn 50%)
('Giày thể thao A', 800.00, 30),     -- ID 3: Giảm 30%
('Đồng hồ thông minh', 2500.00, 50); -- ID 4: Giảm 50% (Giới hạn)


-- Phần 1: Viết một Stored Procedure có tên calculate_discount
--------------------------------------------------------------------------------

-- Yêu cầu: Tạo Procedure calculate_discount(p_id INT, OUT p_final_price NUMERIC)
CREATE OR REPLACE PROCEDURE calculate_discount(
    p_id INT,                       -- Mã sản phẩm cần tính/cập nhật
    OUT p_final_price NUMERIC       -- Giá cuối cùng sau khi giảm giá (OUT parameter)
)
LANGUAGE plpgsql
AS $$
DECLARE
    -- Khai báo biến để lưu trữ giá gốc và phần trăm giảm giá
    v_price NUMERIC;
    v_discount_percent INT;
    v_actual_discount_rate NUMERIC; -- Tỷ lệ giảm giá thực tế
BEGIN
    -- 1. Lấy price và discount_percent của sản phẩm
    SELECT
        price, discount_percent
    INTO
        v_price, v_discount_percent
    FROM
        products
    WHERE
        id = p_id;

    -- Kiểm tra nếu không tìm thấy sản phẩm
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sản phẩm có ID % không tồn tại.', p_id;
        p_final_price := NULL;
        RETURN;
    END IF;

    -- 2. Xử lý giới hạn giảm giá
    -- Yêu cầu 1.c: Nếu phần trăm giảm giá > 50, thì giới hạn chỉ còn 50%
    IF v_discount_percent > 50 THEN
        v_actual_discount_rate := 50;
    ELSE
        v_actual_discount_rate := v_discount_percent;
    END IF;

    -- 3. Tính giá sau giảm: p_final_price = price - (price * discount_percent / 100)
    p_final_price := v_price - (v_price * v_actual_discount_rate / 100);

    -- 4. Cập nhật lại cột price trong bảng products thành giá sau giảm
    UPDATE products
    SET price = p_final_price
    WHERE id = p_id;

    RAISE NOTICE 'Sản phẩm ID % (Giá gốc: %) đã được cập nhật giá mới: % (Giảm %) ',
                 p_id, v_price, p_final_price, v_actual_discount_rate;

END;
$$;


-- Phần 2: Thực thi thử Procedure
--------------------------------------------------------------------------------

-- Yêu cầu 3: Gọi thử

-- Xem dữ liệu TRƯỚC khi cập nhật
RAISE NOTICE '--- TRƯỚC KHI CẬP NHẬT: ---';
SELECT id, name, price, discount_percent FROM products WHERE id IN (1, 2);


-- Trường hợp 1: Giảm giá bình thường (ID 1: 10% -> 500 * 0.9 = 450)
DO $$
DECLARE
    p_final_price NUMERIC;
BEGIN
    CALL calculate_discount(1, p_final_price);

    RAISE NOTICE '--- KẾT QUẢ THỰC THI (ID 1, Giảm 10%): ---';
    RAISE NOTICE 'Giá cuối cùng (p_final_price) trả về là: %', p_final_price;
END $$;


-- Trường hợp 2: Giảm giá vượt quá 50% (ID 2: 60% -> GIỚI HẠN còn 50% -> 1200 * 0.5 = 600)
DO $$
DECLARE
    p_final_price NUMERIC;
    target_id CONSTANT INT := 2;
BEGIN
    CALL calculate_discount(target_id, p_final_price);

    RAISE NOTICE '--- KẾT QUẢ THỰC THI (ID %, Giảm 60% bị giới hạn 50%): ---', target_id;
    RAISE NOTICE 'Giá cuối cùng (p_final_price) trả về là: %', p_final_price;
END $$;


-- Kiểm tra lại dữ liệu trong bảng SAU khi gọi Procedure
RAISE NOTICE '--- SAU KHI CẬP NHẬT: ---';
SELECT id, name, price, discount_percent FROM products WHERE id IN (1, 2);