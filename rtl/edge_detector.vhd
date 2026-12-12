--------------------------------------------------------------------------------
-- Khối     : edge_detector (Phát hiện cạnh lên)
-- Mục đích : Tạo ra ĐÚNG 1 xung dài 1 chu kỳ clock khi tín hiệu chuyển từ '0' -> '1'.
--            Giúp giữ nút lâu vẫn chỉ tính là 1 lần bấm, không làm cửa nhảy liên tục.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity edge_detector is
    port (
        clk       : in  std_logic; -- Xung nhịp hệ thống
        rst       : in  std_logic; -- Reset đồng bộ
        sig_in    : in  std_logic; -- Tín hiệu nút nhấn sạch từ debouncer
        pulse_out : out std_logic  -- Xung đơn dài 1 chu kỳ clock
    );
end entity edge_detector;

architecture rtl of edge_detector is
    signal prev_sig  : std_logic := '0'; -- Lưu trạng thái ở chu kỳ clock trước
    signal pulse_reg : std_logic := '0'; -- Thanh ghi giữ xung ra
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                prev_sig  <= '0';
                pulse_reg <= '0';
            else
                -- Hiện tại = '1' VÀ trước đó = '0' => phát hiện cạnh lên!
                pulse_reg <= sig_in and (not prev_sig);
                prev_sig  <= sig_in; -- Cập nhật giá trị cũ cho chu kỳ sau
            end if;
        end if;
    end process;

    pulse_out <= pulse_reg;
end architecture rtl;
