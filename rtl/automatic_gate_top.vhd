--------------------------------------------------------------------------------
-- Khối     : automatic_gate_top (Mạch đỉnh kết nối toàn bộ hệ thống)
-- Đề tài   : Project 11 - Bộ điều khiển cửa cuốn / cổng tự động thông minh
-- Mục đích : Nối dây (Structural) giữa 3 khối lớn:
--            1) Tiền xử lý ngõ vào: 4 bộ đồng bộ + chống dội phím + bắt cạnh lên
--            2) Khối điều khiển (Control Unit): Moore FSM 6 trạng thái
--            3) Khối dữ liệu & chấp hành (Datapath): Timer 1s, khóa chéo, LED
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity automatic_gate_top is
    generic (
        G_DEBOUNCE_CYCLES       : positive := 1000000;  -- Thời gian chống dội: 20 ms @ 50 MHz
        G_OBSTACLE_DELAY_CYCLES : positive := 50000000  -- Thời gian dừng vật cản: 1.0 s @ 50 MHz
    );
    port (
        clk             : in  std_logic; -- Xung nhịp 50 MHz
        rst             : in  std_logic; -- Nút Reset đồng bộ
        btn_in          : in  std_logic; -- Nút bấm điều khiển (1 nút duy nhất)
        limit_open      : in  std_logic; -- Công tắc hành trình trên (mở hết)
        limit_close     : in  std_logic; -- Công tắc hành trình dưới (đóng hết)
        obstacle_sensor : in  std_logic; -- Cảm biến phát hiện vật cản
        motor_open      : out std_logic; -- Điều khiển động cơ quay mở
        motor_close     : out std_logic; -- Điều khiển động cơ quay đóng
        led_open        : out std_logic; -- LED báo trạng thái mở
        led_close       : out std_logic; -- LED báo trạng thái đóng
        alarm_obstacle  : out std_logic; -- Còi/đèn báo có vật cản
        fault_led       : out std_logic; -- Đèn báo lỗi công tắc hành trình
        seg7_status     : out std_logic_vector(6 downto 0); -- LED 7 đoạn (C/U/O/d/P/E)
        state_code      : out std_logic_vector(2 downto 0)  -- Mã trạng thái để quan sát
    );
end entity automatic_gate_top;

architecture structural of automatic_gate_top is
    -- Các dây nối nội bộ sau khi đã đồng bộ qua input_sync
    signal btn_sync         : std_logic;
    signal limit_open_s     : std_logic;
    signal limit_close_s    : std_logic;
    signal obstacle_s       : std_logic;

    -- Dây nối sau lọc nhiễu phím và tạo xung đơn 1 clock
    signal btn_clean        : std_logic;
    signal btn_pulse        : std_logic;

    -- Các dây điều khiển giữa Khối điều khiển (FSM) và Khối dữ liệu (Datapath)
    signal ctrl_motor_open  : std_logic;
    signal ctrl_motor_close : std_logic;
    signal ctrl_timer_en    : std_logic;
    signal ctrl_timer_clr   : std_logic;
    signal ctrl_alarm       : std_logic;
    signal ctrl_fault       : std_logic;
    signal ctrl_state_code  : std_logic_vector(2 downto 0);
    signal timer_done       : std_logic;
begin
    ----------------------------------------------------------------------------
    -- 1. Khối tiền xử lý ngõ vào (đồng bộ 4 tín hiệu, lọc dội & bắt cạnh nút)
    ----------------------------------------------------------------------------
    u_sync_btn : entity work.input_sync
        generic map (G_RESET_VAL => '0')
        port map (
            clk      => clk,
            rst      => rst,
            async_in => btn_in,
            sync_out => btn_sync
        );

    u_sync_limit_open : entity work.input_sync
        generic map (G_RESET_VAL => '0')
        port map (
            clk      => clk,
            rst      => rst,
            async_in => limit_open,
            sync_out => limit_open_s
        );

    u_sync_limit_close : entity work.input_sync
        generic map (G_RESET_VAL => '0')
        port map (
            clk      => clk,
            rst      => rst,
            async_in => limit_close,
            sync_out => limit_close_s
        );

    u_sync_obstacle : entity work.input_sync
        generic map (G_RESET_VAL => '0')
        port map (
            clk      => clk,
            rst      => rst,
            async_in => obstacle_sensor,
            sync_out => obstacle_s
        );

    -- Lọc nhiễu rung cơ học của nút nhấn
    u_debouncer : entity work.debouncer
        generic map (
            G_STABLE_CYCLES => G_DEBOUNCE_CYCLES,
            G_INIT_VAL      => '0'
        )
        port map (
            clk       => clk,
            rst       => rst,
            noisy_in  => btn_sync,
            clean_out => btn_clean
        );

    -- Chuyển nút nhấn thành xung 1 clock duy nhất để giữ nút lâu không nhảy trạng thái
    u_edge_detector : entity work.edge_detector
        port map (
            clk       => clk,
            rst       => rst,
            sig_in    => btn_clean,
            pulse_out => btn_pulse
        );

    ----------------------------------------------------------------------------
    -- 2. Khối điều khiển trung tâm (Control Unit - Moore FSM)
    ----------------------------------------------------------------------------
    u_gate_fsm : entity work.gate_fsm
        port map (
            clk              => clk,
            rst              => rst,
            btn_pulse        => btn_pulse,
            limit_open_s     => limit_open_s,
            limit_close_s    => limit_close_s,
            obstacle_s       => obstacle_s,
            timer_done       => timer_done,
            ctrl_motor_open  => ctrl_motor_open,
            ctrl_motor_close => ctrl_motor_close,
            ctrl_timer_en    => ctrl_timer_en,
            ctrl_timer_clr   => ctrl_timer_clr,
            ctrl_alarm       => ctrl_alarm,
            ctrl_fault       => ctrl_fault,
            ctrl_state_code  => ctrl_state_code
        );

    ----------------------------------------------------------------------------
    -- 3. Khối dữ liệu & chấp hành (Datapath)
    ----------------------------------------------------------------------------
    u_gate_datapath : entity work.gate_datapath
        generic map (
            G_OBSTACLE_DELAY_CYCLES => G_OBSTACLE_DELAY_CYCLES
        )
        port map (
            clk              => clk,
            rst              => rst,
            ctrl_motor_open  => ctrl_motor_open,
            ctrl_motor_close => ctrl_motor_close,
            ctrl_timer_en    => ctrl_timer_en,
            ctrl_timer_clr   => ctrl_timer_clr,
            ctrl_alarm       => ctrl_alarm,
            ctrl_fault       => ctrl_fault,
            ctrl_state_code  => ctrl_state_code,
            timer_done       => timer_done,
            motor_open       => motor_open,
            motor_close      => motor_close,
            led_open         => led_open,
            led_close        => led_close,
            alarm_obstacle   => alarm_obstacle,
            fault_led        => fault_led,
            seg7_status      => seg7_status,
            state_code       => state_code
        );
end architecture structural;
