--------------------------------------------------------------------------------
-- Khối     : delay_timer (Bộ đếm thời gian trễ)
-- Mục đích : Đếm đúng G_DELAY_CYCLES chu kỳ clock (1 giây ở 50 MHz) khi en = '1'.
--            Khi đếm xong thì bật done = '1' để báo cho FSM đảo chiều mở cửa.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity delay_timer is
    generic (
        G_DELAY_CYCLES : positive := 50000000 -- 1.0 giây ở tần số 50 MHz
    );
    port (
        clk  : in  std_logic; -- Xung nhịp hệ thống
        rst  : in  std_logic; -- Reset toàn hệ thống
        clr  : in  std_logic; -- Xóa bộ đếm về 0 (do FSM điều khiển)
        en   : in  std_logic; -- Cho phép đếm ('1' = đang đếm)
        done : out std_logic  -- Báo đã đếm đủ thời gian ('1' = xong)
    );
end entity delay_timer;

architecture rtl of delay_timer is
    constant C_MAX_CNT : natural := G_DELAY_CYCLES - 1;
    signal cnt_reg     : integer range 0 to C_MAX_CNT := 0; -- Thanh ghi đếm
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' or clr = '1' then
                cnt_reg <= 0; -- Reset hoặc có lệnh xóa -> đưa về 0
            elsif en = '1' then
                if cnt_reg = C_MAX_CNT then
                    cnt_reg <= C_MAX_CNT; -- Giữ nguyên mức tối đa khi đã đủ
                else
                    cnt_reg <= cnt_reg + 1; -- Tăng thêm 1 mỗi chu kỳ clock
                end if;
            end if;
        end if;
    end process;

    -- Khi đang đếm, không bị xóa và chạm mốc cuối -> bật cờ báo xong (done = '1')
    done <= '1' when (en = '1' and clr = '0' and cnt_reg = C_MAX_CNT) else '0';
end architecture rtl;
