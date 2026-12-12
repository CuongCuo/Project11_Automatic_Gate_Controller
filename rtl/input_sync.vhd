--------------------------------------------------------------------------------
-- Khối     : input_sync (Đồng bộ ngõ vào)
-- Mục đích : Đưa tín hiệu từ ngoài (nút nhấn, cảm biến) qua 2 Flip-Flop nối tiếp
--            để đồng bộ với xung clock hệ thống, tránh lỗi nhiễu bất đồng bộ.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity input_sync is
    generic (
        G_RESET_VAL : std_logic := '0' -- Giá trị ban đầu khi Reset
    );
    port (
        clk      : in  std_logic; -- Xung nhịp hệ thống (50 MHz)
        rst      : in  std_logic; -- Reset đồng bộ (mức '1' là reset)
        async_in : in  std_logic; -- Tín hiệu ngoài chưa đồng bộ
        sync_out : out std_logic  -- Tín hiệu đã đồng bộ an toàn
    );
end entity input_sync;

architecture rtl of input_sync is
    -- 2 thanh ghi (Flip-Flop) nối tiếp nhau
    signal sync_ff1 : std_logic := G_RESET_VAL;
    signal sync_ff2 : std_logic := G_RESET_VAL;

    -- Chỉ thị cho Quartus nhận diện đây là mạch đồng bộ 2 tầng
    attribute altera_attribute : string;
    attribute altera_attribute of sync_ff1 : signal is "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS";
begin
    process (clk)
    begin
        if rising_edge(clk) then -- Chỉ chạy ở cạnh lên xung clock
            if rst = '1' then
                sync_ff1 <= G_RESET_VAL;
                sync_ff2 <= G_RESET_VAL;
            else
                sync_ff1 <= async_in; -- Tầng 1: lấy mẫu tín hiệu ngoài
                sync_ff2 <= sync_ff1; -- Tầng 2: chốt ổn định cho mạch sau dùng
            end if;
        end if;
    end process;

    sync_out <= sync_ff2;
end architecture rtl;
