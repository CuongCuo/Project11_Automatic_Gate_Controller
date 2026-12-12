--------------------------------------------------------------------------------
-- Khối     : gate_datapath (Khối dữ liệu & chấp hành)
-- Mục đích : Chứa bộ đếm trễ 1 giây, mạch khóa chéo bảo vệ động cơ (cấm chạy
--            2 chiều cùng lúc), xuất tín hiệu LED đơn và giải mã LED 7 đoạn.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity gate_datapath is
    generic (
        G_OBSTACLE_DELAY_CYCLES : positive := 50000000 -- 1.0 giây ở 50 MHz
    );
    port (
        clk              : in  std_logic;
        rst              : in  std_logic;
        ctrl_motor_open  : in  std_logic; -- Lệnh mở từ FSM
        ctrl_motor_close : in  std_logic; -- Lệnh đóng từ FSM
        ctrl_timer_en    : in  std_logic; -- Cho phép timer chạy
        ctrl_timer_clr   : in  std_logic; -- Xóa timer
        ctrl_alarm       : in  std_logic; -- Cảnh báo vật cản
        ctrl_fault       : in  std_logic; -- Báo lỗi hành trình
        ctrl_state_code  : in  std_logic_vector(2 downto 0); -- Mã trạng thái từ FSM
        timer_done       : out std_logic; -- Báo về FSM khi đủ 1 giây
        motor_open       : out std_logic; -- Ngõ ra điều khiển motor mở
        motor_close      : out std_logic; -- Ngõ ra điều khiển motor đóng
        led_open         : out std_logic; -- Đèn báo đang mở / đã mở
        led_close        : out std_logic; -- Đèn báo đang đóng / đã đóng
        alarm_obstacle   : out std_logic; -- Đèn/còi cảnh báo vật cản
        fault_led        : out std_logic; -- Đèn báo lỗi
        seg7_status      : out std_logic_vector(6 downto 0); -- 7 thanh LED (gfedcba)
        state_code       : out std_logic_vector(2 downto 0)  -- Xuất mã trạng thái ra ngoài
    );
end entity gate_datapath;

architecture rtl of gate_datapath is
begin
    -- 1. Bộ định thời trễ 1 giây (đếm khi FSM bật ctrl_timer_en)
    u_delay_timer : entity work.delay_timer
        generic map (
            G_DELAY_CYCLES => G_OBSTACLE_DELAY_CYCLES
        )
        port map (
            clk  => clk,
            rst  => rst,
            clr  => ctrl_timer_clr,
            en   => ctrl_timer_en,
            done => timer_done
        );

    -- 2. Khóa chéo an toàn phần cứng (Interlock):
    --    Chống chập mạch motor: không bao giờ cho phép motor_open và motor_close cùng = '1',
    --    và lập tức cắt cả 2 chiều nếu đang có lỗi (ctrl_fault = '1').
    motor_open  <= ctrl_motor_open  and (not ctrl_motor_close) and (not ctrl_fault);
    motor_close <= ctrl_motor_close and (not ctrl_motor_open)  and (not ctrl_fault);

    -- 3. Xuất các đèn báo và mã trạng thái
    alarm_obstacle <= ctrl_alarm;
    fault_led      <= ctrl_fault;
    state_code     <= ctrl_state_code;

    -- Đèn mở sáng khi Đang mở ("001") hoặc Đã mở ("010")
    led_open  <= '1' when (ctrl_state_code = "001" or ctrl_state_code = "010") else '0';
    -- Đèn đóng sáng khi Đã đóng ("000") hoặc Đang đóng ("011")
    led_close <= '1' when (ctrl_state_code = "000" or ctrl_state_code = "011") else '0';

    -- 4. Giải mã LED 7 đoạn (tích cực mức thấp '0' là sáng, thứ tự bit: gfedcba)
    process (ctrl_state_code)
    begin
        case ctrl_state_code is
            when "000"  => seg7_status <= "1000110"; -- Chữ 'C' (CLOSED: Đã đóng)
            when "001"  => seg7_status <= "1000001"; -- Chữ 'U' (OPENING / UP: Đang lên)
            when "010"  => seg7_status <= "1000000"; -- Chữ 'O' (OPEN: Đã mở)
            when "011"  => seg7_status <= "0100001"; -- Chữ 'd' (CLOSING / DOWN: Đang xuống)
            when "100"  => seg7_status <= "0001100"; -- Chữ 'P' (PAUSE: Tạm dừng vật cản)
            when "101"  => seg7_status <= "0000110"; -- Chữ 'E' (ERROR: Lỗi công tắc)
            when others => seg7_status <= "1111111"; -- Tắt hết (phòng hờ, tránh Latch)
        end case;
    end process;
end architecture rtl;
