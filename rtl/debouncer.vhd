--------------------------------------------------------------------------------
-- Khối     : debouncer (Lọc chống dội phím)
-- Mục đích : Loại bỏ nhiễu rung cơ học khi nhấn/nhả nút. Ngõ ra chỉ đổi khi
--            tín hiệu vào giữ ổn định đủ G_STABLE_CYCLES chu kỳ clock liên tiếp.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity debouncer is
    generic (
        G_STABLE_CYCLES : positive := 1000000; -- Số chu kỳ ổn định (20 ms ở 50 MHz)
        G_INIT_VAL      : std_logic := '0'     -- Trạng thái ban đầu của nút
    );
    port (
        clk       : in  std_logic; -- Xung nhịp hệ thống
        rst       : in  std_logic; -- Reset đồng bộ
        noisy_in  : in  std_logic; -- Tín hiệu nút nhấn còn nhiễu dội
        clean_out : out std_logic  -- Tín hiệu nút nhấn đã sạch nhiễu
    );
end entity debouncer;

architecture rtl of debouncer is
    constant C_MAX_CNT : natural := G_STABLE_CYCLES - 1;
    signal cnt_reg     : integer range 0 to C_MAX_CNT := 0; -- Bộ đếm thời gian ổn định
    signal clean_reg   : std_logic := G_INIT_VAL;           -- Giá trị sạch đã chốt
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                cnt_reg   <= 0;
                clean_reg <= G_INIT_VAL;
            else
                if noisy_in = clean_reg then
                    -- Nếu ngõ vào giống trạng thái hiện tại -> không đổi, reset bộ đếm
                    cnt_reg <= 0;
                else
                    -- Ngõ vào khác trạng thái hiện tại -> đếm xem có giữ ổn định đủ lâu không
                    if cnt_reg = C_MAX_CNT then
                        clean_reg <= noisy_in; -- Đủ lâu rồi -> cập nhật ngõ ra mới
                        cnt_reg   <= 0;
                    else
                        cnt_reg <= cnt_reg + 1; -- Chưa đủ -> tiếp tục đếm
                    end if;
                end if;
            end if;
        end if;
    end process;

    clean_out <= clean_reg;
end architecture rtl;
