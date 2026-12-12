--------------------------------------------------------------------------------
-- Testbench : tb_automatic_gate
-- Mục đích  : Tự động kiểm tra toàn bộ hoạt động bình thường và các tình huống
--             đặc biệt (corner case) của mạch automatic_gate_top.
--             Tự đếm số bài test Đạt (PASS) / Lỗi (FAIL) và kiểm tra an toàn.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_automatic_gate is
end entity tb_automatic_gate;

architecture sim of tb_automatic_gate is
    -- Thông số mô phỏng (thu nhỏ thời gian đếm để chạy nhanh, dễ nhìn sóng)
    constant C_CLK_PERIOD     : time     := 20 ns; -- Chu kỳ clock 20 ns (50 MHz)
    constant C_DEB_CYCLES     : positive := 5;     -- Chống dội thu nhỏ còn 5 chu kỳ
    constant C_DELAY_CYCLES   : positive := 20;    -- Trễ 1 giây thu nhỏ còn 20 chu kỳ (400 ns)

    -- Bảng mã 6 trạng thái (khớp với gate_fsm)
    constant C_ST_CLOSED         : std_logic_vector(2 downto 0) := "000";
    constant C_ST_OPENING        : std_logic_vector(2 downto 0) := "001";
    constant C_ST_OPEN           : std_logic_vector(2 downto 0) := "010";
    constant C_ST_CLOSING        : std_logic_vector(2 downto 0) := "011";
    constant C_ST_OBSTACLE_PAUSE : std_logic_vector(2 downto 0) := "100";
    constant C_ST_FAULT          : std_logic_vector(2 downto 0) := "101";

    -- Tín hiệu nối vào mạch cần kiểm tra (DUT = Device Under Test)
    signal clk             : std_logic := '0';
    signal rst             : std_logic := '1';
    signal btn_in          : std_logic := '0';
    signal limit_open      : std_logic := '0';
    signal limit_close     : std_logic := '1';
    signal obstacle_sensor : std_logic := '0';

    signal motor_open      : std_logic;
    signal motor_close     : std_logic;
    signal led_open        : std_logic;
    signal led_close       : std_logic;
    signal alarm_obstacle  : std_logic;
    signal fault_led       : std_logic;
    signal seg7_status     : std_logic_vector(6 downto 0);
    signal state_code      : std_logic_vector(2 downto 0);

    -- Biến điều khiển dừng mô phỏng & đếm kết quả PASS/FAIL
    signal sim_done        : boolean := false;
    shared variable v_pass_cnt : integer := 0;
    shared variable v_fail_cnt : integer := 0;

    -- Thủ tục kiểm tra điều kiện: đúng tăng PASS, sai tăng FAIL và báo lỗi
    procedure check_cond (
        cond     : in boolean;
        msg      : in string
    ) is
    begin
        if cond then
            v_pass_cnt := v_pass_cnt + 1;
            report "[PASS] " & msg severity note;
        else
            v_fail_cnt := v_fail_cnt + 1;
            report "[FAIL] " & msg severity error;
        end if;
    end procedure check_cond;
begin
    -- Bộ tạo xung clock 50 MHz (đảo mức mỗi 10 ns cho tới khi mô phỏng xong)
    clk <= not clk after C_CLK_PERIOD / 2 when not sim_done else '0';

    -- Gắn mạch chính (DUT) vào Testbench để chạy thử
    dut : entity work.automatic_gate_top
        generic map (
            G_DEBOUNCE_CYCLES       => C_DEB_CYCLES,
            G_OBSTACLE_DELAY_CYCLES => C_DELAY_CYCLES
        )
        port map (
            clk             => clk,
            rst             => rst,
            btn_in          => btn_in,
            limit_open      => limit_open,
            limit_close     => limit_close,
            obstacle_sensor => obstacle_sensor,
            motor_open      => motor_open,
            motor_close     => motor_close,
            led_open        => led_open,
            led_close       => led_close,
            alarm_obstacle  => alarm_obstacle,
            fault_led       => fault_led,
            seg7_status     => seg7_status,
            state_code      => state_code
        );

    ----------------------------------------------------------------------------
    -- Bộ giám sát an toàn liên tục (chạy tự động mỗi chu kỳ clock)
    -- Kiểm tra 2 luật bất biến: không bao giờ bật 2 motor cùng lúc & LED 7 đoạn phải đúng
    ----------------------------------------------------------------------------
    p_invariant : process (clk)
    begin
        if rising_edge(clk) then
            if rst = '0' then
                -- Luật 1: Cấm motor mở và motor đóng cùng bằng '1'
                if (motor_open = '1' and motor_close = '1') then
                    v_fail_cnt := v_fail_cnt + 1;
                    report "[FAIL] INVARIANT VIOLATED: motor_open and motor_close both '1'!" severity error;
                end if;

                -- Luật 2: Chữ trên LED 7 đoạn phải khớp với trạng thái hiện tại
                case state_code is
                    when C_ST_CLOSED =>
                        if seg7_status /= "1000110" then
                            v_fail_cnt := v_fail_cnt + 1;
                            report "[FAIL] seg7_status mismatch in ST_CLOSED" severity error;
                        end if;
                    when C_ST_OPENING =>
                        if seg7_status /= "1000001" then
                            v_fail_cnt := v_fail_cnt + 1;
                            report "[FAIL] seg7_status mismatch in ST_OPENING" severity error;
                        end if;
                    when C_ST_OPEN =>
                        if seg7_status /= "1000000" then
                            v_fail_cnt := v_fail_cnt + 1;
                            report "[FAIL] seg7_status mismatch in ST_OPEN" severity error;
                        end if;
                    when C_ST_CLOSING =>
                        if seg7_status /= "0100001" then
                            v_fail_cnt := v_fail_cnt + 1;
                            report "[FAIL] seg7_status mismatch in ST_CLOSING" severity error;
                        end if;
                    when C_ST_OBSTACLE_PAUSE =>
                        if seg7_status /= "0001100" then
                            v_fail_cnt := v_fail_cnt + 1;
                            report "[FAIL] seg7_status mismatch in ST_OBSTACLE_PAUSE" severity error;
                        end if;
                    when C_ST_FAULT =>
                        if seg7_status /= "0000110" then
                            v_fail_cnt := v_fail_cnt + 1;
                            report "[FAIL] seg7_status mismatch in ST_FAULT" severity error;
                        end if;
                    when others =>
                        null;
                end case;
            end if;
        end if;
    end process p_invariant;

    ----------------------------------------------------------------------------
    -- Kịch bản mô phỏng chính (giả lập người dùng bấm nút & cảm biến)
    ----------------------------------------------------------------------------
    p_stim : process
        -- Thủ tục chờ n chu kỳ clock
        procedure wait_cycles (n : in positive) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
            end loop;
            wait for 1 ns; -- Nhích nhẹ sau cạnh lên để đọc tín hiệu ổn định
        end procedure wait_cycles;

        -- Thủ tục giả lập 1 lần bấm rồi nhả nút hợp lệ
        procedure press_button (hold_cycles : in positive := 10) is
        begin
            btn_in <= '1';
            wait_cycles(hold_cycles);
            btn_in <= '0';
            wait_cycles(10); -- Chờ nhả nút ổn định xong
        end procedure press_button;

        variable t_pause_start : time;
        variable t_pause_end   : time;
        variable pause_cycles  : integer;
    begin
        report "=== Starting Automatic Gate Controller Testbench (Project 11) ===" severity note;

        ------------------------------------------------------------------------
        -- TC1: Kiểm tra Reset -> cửa phải ở trạng thái ĐÓNG (ST_CLOSED), motor tắt
        ------------------------------------------------------------------------
        rst             <= '1';
        btn_in          <= '0';
        limit_open      <= '0';
        limit_close     <= '1';
        obstacle_sensor <= '0';
        wait_cycles(4);
        rst <= '0';
        wait_cycles(3);
        check_cond(state_code = C_ST_CLOSED and motor_open = '0' and motor_close = '0' and led_close = '1',
                   "TC1: Reset initializes to ST_CLOSED with motors OFF");

        ------------------------------------------------------------------------
        -- TC2: Kiểm tra chống dội phím (nhiễu ngắn < 5 chu kỳ phải bị bỏ qua)
        ------------------------------------------------------------------------
        btn_in <= '1'; wait_cycles(2);
        btn_in <= '0'; wait_cycles(2);
        btn_in <= '1'; wait_cycles(3); -- Nhấn quá ngắn (< 5 chu kỳ) -> coi như nhiễu
        btn_in <= '0'; wait_cycles(8);
        check_cond(state_code = C_ST_CLOSED,
                   "TC2: Mechanical bounce (< 5 cycles) rejected; gate remains ST_CLOSED");

        ------------------------------------------------------------------------
        -- TC3: Mở cửa & giữ nút lâu (CLOSED -> OPENING -> OPEN)
        --      Giữ nút 25 chu kỳ vẫn chỉ tính 1 lần bấm duy nhất
        ------------------------------------------------------------------------
        btn_in <= '1';
        wait_cycles(25);
        check_cond(state_code = C_ST_OPENING and motor_open = '1' and motor_close = '0',
                   "TC3a: Valid button press transitions ST_CLOSED -> ST_OPENING");
        -- Cửa bắt đầu rời khỏi công tắc đáy, sau đó nhả nút
        limit_close <= '0';
        btn_in <= '0';
        wait_cycles(10);
        check_cond(state_code = C_ST_OPENING,
                   "TC3b: Long button hold/release stays cleanly in ST_OPENING");

        -- Tình huống phụ: Gặp vật cản khi ĐANG MỞ -> bỏ qua, cửa vẫn mở tiếp
        obstacle_sensor <= '1';
        wait_cycles(6);
        check_cond(state_code = C_ST_OPENING and motor_open = '1' and alarm_obstacle = '0',
                   "TC3c: Obstacle while OPENING does NOT stop or reverse gate");
        obstacle_sensor <= '0';
        wait_cycles(4);

        -- Tình huống phụ: Bấm nút khi ĐANG MỞ -> bỏ qua để bảo vệ động cơ
        press_button(10);
        check_cond(state_code = C_ST_OPENING and motor_open = '1',
                   "TC3d: Button press during OPENING ignored to protect motor");

        -- Cửa mở chạm công tắc hành trình trên -> chuyển sang ST_OPEN
        limit_open <= '1';
        wait_cycles(4);
        check_cond(state_code = C_ST_OPEN and motor_open = '0' and motor_close = '0' and led_open = '1',
                   "TC3e: Reaching limit_open transitions ST_OPENING -> ST_OPEN");

        ------------------------------------------------------------------------
        -- TC4: Chu trình đóng bình thường (OPEN -> CLOSING -> CLOSED)
        ------------------------------------------------------------------------
        press_button(10);
        check_cond(state_code = C_ST_CLOSING and motor_close = '1' and motor_open = '0',
                   "TC4a: Button press in ST_OPEN transitions to ST_CLOSING");
        limit_open <= '0';
        wait_cycles(6);

        -- Cửa đóng chạm công tắc dưới -> chuyển về ST_CLOSED
        limit_close <= '1';
        wait_cycles(4);
        check_cond(state_code = C_ST_CLOSED and motor_close = '0' and led_close = '1',
                   "TC4b: Reaching limit_close transitions ST_CLOSING -> ST_CLOSED");

        ------------------------------------------------------------------------
        -- TC5: Gặp vật cản khi ĐANG ĐÓNG -> Dừng đúng 1s (20 chu kỳ) -> Tự mở lại
        ------------------------------------------------------------------------
        -- Mở cửa lên trước để chuẩn bị test đóng
        press_button(10);
        limit_close <= '0';
        wait_cycles(4);
        limit_open <= '1';
        wait_cycles(4);
        check_cond(state_code = C_ST_OPEN, "TC5a: Gate back at ST_OPEN before obstacle test");

        -- Bấm nút cho cửa bắt đầu đóng xuống
        press_button(10);
        limit_open <= '0';
        wait_cycles(5);
        check_cond(state_code = C_ST_CLOSING and motor_close = '1',
                   "TC5b: Gate is ST_CLOSING before obstacle appears");

        -- Vật cản xuất hiện -> ghi lại thời điểm bắt đầu dừng để đo độ trễ
        obstacle_sensor <= '1';
        wait until state_code = C_ST_OBSTACLE_PAUSE for 10 * C_CLK_PERIOD;
        t_pause_start := now;
        check_cond(state_code = C_ST_OBSTACLE_PAUSE and motor_open = '0' and motor_close = '0' and alarm_obstacle = '1',
                   "TC5c: Obstacle triggers ST_OBSTACLE_PAUSE with both motors OFF and alarm ON");

        -- Thử bỏ vật cản ra giữa chừng -> cửa vẫn phải chờ hết 1s mới mở lại
        wait_cycles(5);
        obstacle_sensor <= '0';
        check_cond(state_code = C_ST_OBSTACLE_PAUSE,
                   "TC5d: Gate keeps pausing even after obstacle clears mid-timer");

        -- Chờ hết 20 chu kỳ (tương đương 1s) xem cửa có tự đảo chiều sang ST_OPENING không
        wait until state_code = C_ST_OPENING for (C_DELAY_CYCLES + 5) * C_CLK_PERIOD;
        t_pause_end := now;
        pause_cycles := integer((t_pause_end - t_pause_start) / C_CLK_PERIOD);
        check_cond(state_code = C_ST_OPENING and motor_open = '1' and alarm_obstacle = '0' and pause_cycles = C_DELAY_CYCLES,
                   "TC5e: After exact 1s pause (" & integer'image(pause_cycles) & " cycles), gate auto-reverses to ST_OPENING");

        -- Cửa mở lên tới đỉnh
        limit_open <= '1';
        wait_cycles(4);
        check_cond(state_code = C_ST_OPEN, "TC5f: Auto-reversed gate reaches ST_OPEN");

        ------------------------------------------------------------------------
        -- TC6: Vật cản nằm lì suốt quá trình dừng 1s -> Hết 1s vẫn tự mở lại
        ------------------------------------------------------------------------
        press_button(10);
        limit_open <= '0';
        obstacle_sensor <= '1'; -- Vật cản giữ nguyên mức '1'
        wait until state_code = C_ST_OBSTACLE_PAUSE for 10 * C_CLK_PERIOD;
        check_cond(state_code = C_ST_OBSTACLE_PAUSE,
                   "TC6a: Persistent obstacle puts closing gate into ST_OBSTACLE_PAUSE");
        wait until state_code = C_ST_OPENING for (C_DELAY_CYCLES + 5) * C_CLK_PERIOD;
        check_cond(state_code = C_ST_OPENING and motor_open = '1',
                   "TC6b: Even with persistent obstacle, gate auto-reverses to ST_OPENING after 1s");
        obstacle_sensor <= '0';
        limit_open <= '1';
        wait_cycles(4);

        ------------------------------------------------------------------------
        -- TC7: Lỗi chập cả 2 công tắc hành trình -> vào ST_FAULT, tắt hết motor
        ------------------------------------------------------------------------
        limit_open  <= '1';
        limit_close <= '1';
        wait_cycles(4);
        check_cond(state_code = C_ST_FAULT and motor_open = '0' and motor_close = '0' and fault_led = '1',
                   "TC7a: Dual limit switches active triggers ST_FAULT with motors OFF and fault_led ON");

        -- Đang lỗi mà bấm nút cũng KHÔNG được phép thoát khỏi ST_FAULT
        press_button(10);
        check_cond(state_code = C_ST_FAULT and fault_led = '1',
                   "TC7b: Cannot exit ST_FAULT while dual limit fault persists");

        -- Hết lỗi công tắc -> cửa vẫn đứng chờ người dùng bấm nút xác nhận
        limit_open  <= '0';
        limit_close <= '1';
        wait_cycles(4);
        check_cond(state_code = C_ST_FAULT,
                   "TC7c: Gate waits safely in ST_FAULT until operator acknowledgement");

        -- Bấm nút xác nhận sau khi hết lỗi -> cửa mở lên an toàn
        press_button(10);
        check_cond(state_code = C_ST_OPENING and fault_led = '0' and motor_open = '1',
                   "TC7d: Operator button after fault clears safely transitions to ST_OPENING");
        limit_close <= '0';
        limit_open  <= '1';
        wait_cycles(4);

        ------------------------------------------------------------------------
        -- TC8: Cửa đang Mở nhưng công tắc Đóng đã chạm sẵn -> bấm nút về luôn ST_CLOSED
        ------------------------------------------------------------------------
        limit_open <= '0';
        wait_cycles(3);
        limit_close <= '1';
        wait_cycles(3);
        press_button(10);
        check_cond(state_code = C_ST_CLOSED and motor_close = '0',
                   "TC8: In ST_OPEN with limit_close already '1', button goes safely to ST_CLOSED without running motor");

        ------------------------------------------------------------------------
        -- Tổng kết kết quả mô phỏng
        ------------------------------------------------------------------------
        wait_cycles(5);
        report "=== Simulation Finished: PASS = " & integer'image(v_pass_cnt) &
               ", FAIL = " & integer'image(v_fail_cnt) & " ===" severity note;
        assert v_fail_cnt = 0
            report "Testbench had " & integer'image(v_fail_cnt) & " failure(s)!"
            severity failure;

        sim_done <= true;
        wait;
    end process p_stim;
end architecture sim;
