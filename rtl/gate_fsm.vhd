--------------------------------------------------------------------------------
-- Khối     : gate_fsm (Khối điều khiển trung tâm - Moore FSM 6 trạng thái)
-- Mục đích : Quyết định cửa đang ở trạng thái nào và ra lệnh cho động cơ / timer.
--            Thiết kế 2 process chuẩn (1 nhớ trạng thái, 1 tính trạng thái kế)
--            và có gán mặc định đầy đủ để KHÔNG sinh ra Latch ngoài ý muốn.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity gate_fsm is
    port (
        clk              : in  std_logic; -- Xung nhịp hệ thống
        rst              : in  std_logic; -- Reset về trạng thái ĐÓNG
        btn_pulse        : in  std_logic; -- Xung nút nhấn (1 chu kỳ)
        limit_open_s     : in  std_logic; -- Công tắc hành trình trên (đã đồng bộ)
        limit_close_s    : in  std_logic; -- Công tắc hành trình dưới (đã đồng bộ)
        obstacle_s       : in  std_logic; -- Cảm biến vật cản (đã đồng bộ)
        timer_done       : in  std_logic; -- Báo đã đếm đủ 1 giây từ Datapath
        ctrl_motor_open  : out std_logic; -- Lệnh mở cửa
        ctrl_motor_close : out std_logic; -- Lệnh đóng cửa
        ctrl_timer_en    : out std_logic; -- Lệnh cho phép timer đếm
        ctrl_timer_clr   : out std_logic; -- Lệnh xóa timer về 0
        ctrl_alarm       : out std_logic; -- Lệnh bật còi/đèn báo vật cản
        ctrl_fault       : out std_logic; -- Lệnh bật đèn báo lỗi cảm biến
        ctrl_state_code  : out std_logic_vector(2 downto 0) -- Mã 3-bit trạng thái
    );
end entity gate_fsm;

architecture rtl of gate_fsm is
    -- 6 trạng thái hoạt động của cửa cuốn
    type t_gate_state is (
        ST_CLOSED,         -- 000: Đã đóng hoàn toàn
        ST_OPENING,        -- 001: Đang mở lên
        ST_OPEN,           -- 010: Đã mở hoàn toàn
        ST_CLOSING,        -- 011: Đang đóng xuống
        ST_OBSTACLE_PAUSE, -- 100: Dừng 1 giây do gặp vật cản khi đóng
        ST_FAULT           -- 101: Lỗi chập cả 2 công tắc hành trình
    );

    signal state_reg  : t_gate_state := ST_CLOSED; -- Trạng thái hiện tại (Flip-Flop)
    signal next_state : t_gate_state;              -- Trạng thái kế tiếp (tổ hợp)
begin
    -- 1. Process đồng bộ: cập nhật trạng thái tại mỗi cạnh lên clock
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state_reg <= ST_CLOSED; -- Khi Reset luôn về trạng thái ĐÓNG an toàn
            else
                state_reg <= next_state;
            end if;
        end if;
    end process;

    -- 2. Process tổ hợp: tính trạng thái kế tiếp và ngõ ra Moore (chỉ phụ thuộc state_reg)
    process (state_reg, btn_pulse, limit_open_s, limit_close_s, obstacle_s, timer_done)
        variable v_dual_limit_fault : std_logic; -- Cờ báo lỗi 2 công tắc chạm cùng lúc
    begin
        -- Gán giá trị mặc định an toàn cho mọi tín hiệu -> tránh tạo Latch
        next_state       <= state_reg;
        ctrl_motor_open  <= '0';
        ctrl_motor_close <= '0';
        ctrl_timer_en    <= '0';
        ctrl_timer_clr   <= '1'; -- Mặc định giữ timer ở 0
        ctrl_alarm       <= '0';
        ctrl_fault       <= '0';
        ctrl_state_code  <= "000";

        -- Kiểm tra lỗi vô lý: công tắc trên và dưới cùng kích hoạt ('1')
        v_dual_limit_fault := limit_open_s and limit_close_s;

        case state_reg is
            when ST_CLOSED => -- Đang đóng kín
                ctrl_state_code <= "000";
                if v_dual_limit_fault = '1' then
                    next_state <= ST_FAULT;
                elsif btn_pulse = '1' then
                    -- Nếu cửa đã ở sẵn đỉnh trên thì sang ST_OPEN, không thì mở lên
                    if limit_open_s = '1' then
                        next_state <= ST_OPEN;
                    else
                        next_state <= ST_OPENING;
                    end if;
                end if;

            when ST_OPENING => -- Đang mở lên (bỏ qua nút nhấn và vật cản)
                ctrl_state_code <= "001";
                ctrl_motor_open <= '1';
                if v_dual_limit_fault = '1' then
                    next_state <= ST_FAULT;
                elsif limit_open_s = '1' then
                    next_state <= ST_OPEN; -- Chạm giới hạn trên -> dừng lại
                end if;

            when ST_OPEN => -- Đang mở hoàn toàn
                ctrl_state_code <= "010";
                if v_dual_limit_fault = '1' then
                    next_state <= ST_FAULT;
                elsif btn_pulse = '1' then
                    -- Nếu đã ở sẵn đáy dưới thì sang ST_CLOSED, không thì đóng xuống
                    if limit_close_s = '1' then
                        next_state <= ST_CLOSED;
                    else
                        next_state <= ST_CLOSING;
                    end if;
                end if;

            when ST_CLOSING => -- Đang đóng xuống (ưu tiên kiểm tra lỗi -> vật cản -> chạm đáy)
                ctrl_state_code  <= "011";
                ctrl_motor_close <= '1';
                if v_dual_limit_fault = '1' then
                    next_state <= ST_FAULT;
                elsif obstacle_s = '1' then
                    next_state <= ST_OBSTACLE_PAUSE; -- Gặp vật cản -> dừng khẩn cấp!
                elsif limit_close_s = '1' then
                    next_state <= ST_CLOSED; -- Chạm giới hạn dưới -> đóng xong
                end if;

            when ST_OBSTACLE_PAUSE => -- Đứng yên 1 giây, bật cảnh báo, chạy bộ đếm timer
                ctrl_state_code <= "100";
                ctrl_timer_en   <= '1'; -- Cho timer đếm
                ctrl_timer_clr  <= '0'; -- Nhả lệnh xóa timer
                ctrl_alarm      <= '1'; -- Bật báo động vật cản
                if v_dual_limit_fault = '1' then
                    next_state <= ST_FAULT;
                elsif timer_done = '1' then
                    -- Hết 1 giây -> tự động đảo chiều mở cửa lên lại
                    if limit_open_s = '1' then
                        next_state <= ST_OPEN;
                    else
                        next_state <= ST_OPENING;
                    end if;
                end if;

            when ST_FAULT => -- Trạng thái lỗi: tắt motor, bật đèn lỗi, chờ sửa lỗi + bấm nút
                ctrl_state_code <= "101";
                ctrl_fault      <= '1';
                if v_dual_limit_fault = '0' and btn_pulse = '1' then
                    -- Khi hết lỗi VÀ người dùng bấm nút xác nhận -> mở cửa an toàn
                    if limit_open_s = '1' then
                        next_state <= ST_OPEN;
                    else
                        next_state <= ST_OPENING;
                    end if;
                end if;

            when others => -- Nhánh phòng hờ trạng thái lạ -> quay về ST_CLOSED
                ctrl_state_code <= "101";
                ctrl_fault      <= '1';
                next_state      <= ST_CLOSED;
        end case;
    end process;
end architecture rtl;
