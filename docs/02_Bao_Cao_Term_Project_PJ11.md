# Báo Cáo Term Project — Học Phần Điện Tử Số (UET ECE2059)

**Đề tài 11:** Bộ điều khiển cửa cuốn / Cổng tự động thông minh (*Automatic Gate Controller*)  
**Ngôn ngữ thiết kế:** VHDL (chuẩn thiết kế đồng bộ, phân cấp cấu trúc)  
**Công cụ kiểm chứng & tổng hợp:** ModelSim Intel FPGA Edition 10.5b & Quartus Prime 25.1std.0 Lite Edition  

---

## Phần 1. Thiết Kế Kiến Trúc Hệ Thống (25%)

> Chi tiết sơ đồ khối, biểu đồ trạng thái và bảng chuyển trạng thái xem tại [01_Kien_Truc_He_Thong.md](01_Kien_Truc_He_Thong.md).

### 1.1. Tóm tắt kiến trúc phân cấp (Structural / Hierarchical Modeling)
Top-level entity [`automatic_gate_top`](../rtl/automatic_gate_top.vhd) kết nối 3 phân hệ rõ ràng:
1. **Tiền xử lý ngõ vào (Input Conditioning)**:
   - 4 khối [`input_sync`](../rtl/input_sync.vhd) (2 tầng Flip-Flop) đồng bộ hóa `btn_in`, `limit_open`, `limit_close`, `obstacle_sensor` về miền xung nhịp `clk` (50 MHz), khử *metastability*.
   - Khối [`debouncer`](../rtl/debouncer.vhd) lọc nhiễu cơ học nút nhấn (`G_DEBOUNCE_CYCLES = 1,000,000` chu kỳ = 20 ms @ 50 MHz).
   - Khối [`edge_detector`](../rtl/edge_detector.vhd) tạo xung đơn `btn_pulse` rộng 1 chu kỳ clock ở cạnh lên, đảm bảo giữ nút lâu không làm nhảy trạng thái liên tục.
2. **Khối điều khiển (Control Unit — Moore FSM)**:
   - Khối [`gate_fsm`](../rtl/gate_fsm.vhd) triển khai FSM Moore 6 trạng thái: `ST_CLOSED` (`000`), `ST_OPENING` (`001`), `ST_OPEN` (`010`), `ST_CLOSING` (`011`), `ST_OBSTACLE_PAUSE` (`100`), `ST_FAULT` (`101`).
   - Đáp ứng đúng chu trình 1 nút nhấn: **Đóng → Đang mở → Mở hoàn toàn → Đang đóng → Đóng**.
   - Xử lý ngắt vật cản an toàn khi đang đóng (`ST_CLOSING` + `obstacle_s='1'` → `ST_OBSTACLE_PAUSE` dừng động cơ 1 giây → tự động đảo chiều `ST_OPENING`).
   - Xử lý ngoại lệ hỏng công tắc hành trình (`limit_open_s='1' AND limit_close_s='1'` → `ST_FAULT` cắt động cơ ngay lập tức).
3. **Khối dữ liệu & chấp hành (Datapath)**:
   - Khối [`delay_timer`](../rtl/delay_timer.vhd) đếm chính xác `G_OBSTACLE_DELAY_CYCLES = 50,000,000` chu kỳ (= 1.000 s @ 50 MHz).
   - Khối [`gate_datapath`](../rtl/gate_datapath.vhd) chứa `delay_timer`, mạch **khóa chéo an toàn phần cứng (Hardware Safety Interlock)** ngăn tuyệt đối `motor_open` và `motor_close` bật cùng lúc, mạch lái LED báo trạng thái (`led_open`, `led_close`, `alarm_obstacle`, `fault_led`) và bộ giải mã LED 7 đoạn (`seg7_status`: `C`, `U`, `O`, `d`, `P`, `E`).

---

## Phần 2. Phân Tích Mã Nguồn VHDL & Kết Quả Tổng Hợp RTL (30%)

### 2.1. Tuân thủ chuẩn thiết kế đồng bộ & Không tạo latch ngoài ý muốn
- **100% đồng bộ xung nhịp**: Toàn bộ các phần tử nhớ sử dụng `if rising_edge(clk) then` với Reset đồng bộ (`if rst = '1' then`).
- **Không tạo latch ngoài ý muốn**:
  - Trong `gate_fsm.vhd`, khối tổ hợp `next_state` và ngõ ra `ctrl_*` gán giá trị mặc định cho toàn bộ 8 tín hiệu ở đầu `process` và có nhánh `when others =>` trong `case`.
  - Trong `gate_datapath.vhd`, bộ giải mã 7 đoạn có đầy đủ các nhánh và `when others => seg7_status <= "1111111"`.
- **Phân cấp cấu trúc**: `automatic_gate_top` sử dụng kiến trúc `structural`, ánh xạ từng module con qua `entity work.<module> port map (...)`.

### 2.2. Kết quả tổng hợp từ Quartus Prime (Cyclone V `5CGXFC7C7F23C8`)
Kết quả trích xuất trực tiếp từ file báo cáo tổng hợp [automatic_gate_controller.map.rpt](../quartus/output_files/automatic_gate_controller.map.rpt):
- **Trạng thái tổng hợp**: `Successful — 0 errors, 3 warnings` (không có bất kỳ cảnh báo `latch` nào).
  - Cảnh báo duy nhất liên quan chân I/O là `Pin "seg7_status[4]" is stuck at GND` — đúng về mặt logic vì thanh `e` (bit 4 của `gfedcba`, tích cực mức thấp) luôn sáng (`'0'`) trong cả 6 ký tự `C, U, O, d, P, E`.
- **Tài nguyên phần cứng sử dụng**:
  - Tổng số Flip-Flop (Dedicated logic registers): **63** (trong đó 60 thanh ghi dùng Synchronous Clear, **0 Asynchronous Clear**, **0 Latch**).
  - Tổng số Combinational ALUTs: **101** (~63 ALMs).
  - Tổng số chân I/O: **22** (6 ngõ vào, 16 ngõ ra).
  - Mã hóa FSM được Quartus tối ưu tự động sang **One-Hot** (6 thanh ghi cho 6 trạng thái trong `gate_fsm`).

| Thực thể trong phân cấp | Combinational ALUTs | Dedicated Logic Registers | Chức năng phân bổ thanh ghi |
| :--- | :---: | :---: | :--- |
| `input_sync` (x4) | 0 | 8 (2 x 4) | Đồng bộ 2 tầng FF cho 4 tín hiệu vào |
| `debouncer` | 27 | 21 | Bộ đếm 20-bit + 1 FF `clean_reg` |
| `edge_detector` | 1 | 2 | `prev_sig` + `pulse_reg` |
| `gate_fsm` | 24 | 6 | Thanh ghi trạng thái One-Hot (6 trạng thái) |
| `gate_datapath` (`delay_timer`) | 49 (41) | 26 (26) | Bộ đếm trễ 26-bit (đếm 50,000,000 chu kỳ) |
| **Tổng cộng (`automatic_gate_top`)** | **101** | **63** | **0 Latch, 0 DSP, 0 Block Memory** |

> **Hướng dẫn chụp Sơ đồ khối RTL (RTL Schematic) cho báo cáo nộp:**
> 1. Mở Quartus Prime, chọn **File → Open Project** → trỏ tới `quartus/automatic_gate_controller.qpf`.
> 2. Chọn **Tools → Netlist Viewers → RTL Viewer**.
> 3. Chụp màn hình sơ đồ mức đỉnh (`automatic_gate_top`) và mở rộng (`+`) vào `u_gate_fsm` và `u_gate_datapath` để đính kèm vào bản nộp cuối cùng.

---

## Phần 3. Kiểm Chứng & Mô Phỏng (25%)

### 3.1. Testbench tự động kiểm tra (Self-Checking Testbench)
File [`tb_automatic_gate.vhd`](../tb/tb_automatic_gate.vhd) sử dụng cơ chế kiểm tra tự động (`check_cond` đếm `PASS/FAIL`) kết hợp tiến trình giám sát bất biến mỗi chu kỳ xung nhịp (`p_invariant`):
- **Thông số mô phỏng (tại `f_clk = 50 MHz`, `T_clk = 20 ns`)**:
  - `G_DEBOUNCE_CYCLES = 5` chu kỳ (thu nhỏ từ 20 ms để dễ quan sát dạng sóng).
  - `G_OBSTACLE_DELAY_CYCLES = 20` chu kỳ = **400 ns** (đại diện chính xác cho độ trễ 1.0 giây).

### 3.2. Kết quả chạy thực tế trên ModelSim (`PASS = 22, FAIL = 0`)
Log đầy đủ lưu tại [`transcript.log`](../sim/transcript.log):

| Test Case | Kịch bản & Corner Case kiểm tra | Mốc thời gian trên Waveform | Kết quả |
| :--- | :--- | :---: | :---: |
| **TC1** | Reset đồng bộ khởi tạo về `ST_CLOSED`, 2 động cơ tắt | `131 ns` | **PASS** |
| **TC2** | Nhiễu dội phím (`< 5` chu kỳ) bị lọc bỏ hoàn toàn | `431 ns` | **PASS** |
| **TC3a–3b** | Nhấn giữ nút lâu (25 chu kỳ) chỉ tạo 1 xung kích hoạt `ST_CLOSED → ST_OPENING` | `931 ns – 1131 ns` | **PASS** |
| **TC3c** | **Corner case:** Vật cản xuất hiện khi đang mở (`ST_OPENING`) không làm dừng/đảo chiều | `1251 ns` | **PASS** |
| **TC3d** | **Corner case:** Nhấn nút khi đang mở (`ST_OPENING`) bị bỏ qua an toàn, tránh sốc động cơ | `1731 ns` | **PASS** |
| **TC3e** | Chạm công tắc hành trình trên `limit_open = '1'` → `ST_OPEN` | `1811 ns` | **PASS** |
| **TC4a–4b** | Chu trình đóng chuẩn: `ST_OPEN` → nhấn nút → `ST_CLOSING` → `limit_close = '1'` → `ST_CLOSED` | `2211 ns – 2411 ns` | **PASS** |
| **TC5b–5c** | Gặp vật cản khi đang đóng (`ST_CLOSING` + `obstacle_sensor = '1'`) → ngắt motor ngay lập tức, bật `alarm_obstacle`, vào `ST_OBSTACLE_PAUSE` | `3471 ns – 3530 ns` | **PASS** |
| **TC5d–5e** | **Đo thời gian trễ 1s:** Vật cản hết giữa chừng vẫn giữ đủ thời gian trễ; tự động đảo chiều sang `ST_OPENING` tại `3930 ns` | `3530 ns → 3930 ns` (**400 ns = đúng 20 chu kỳ**) | **PASS** |
| **TC6a–6b** | **Corner case:** Vật cản vẫn còn sau khi hết 1s → cổng vẫn tự động đảo chiều mở ngược lại | `4470 ns → 4870 ns` (**400 ns = đúng 20 chu kỳ**) | **PASS** |
| **TC7a–7d** | **Corner case:** Chập đồng thời 2 công tắc hành trình (`limit_open='1' & limit_close='1'`) → vào `ST_FAULT`, cắt motor, bật `fault_led`; chỉ mở lại an toàn sau khi hết lỗi + xác nhận nút nhấn | `5031 ns – 5911 ns` | **PASS** |
| **TC8** | **Corner case:** Ở `ST_OPEN` nhưng `limit_close` đã ở mức `'1'`, nhấn nút chuyển thẳng `ST_CLOSED` không bật `motor_close` | `6511 ns` | **PASS** |
| **Invariant** | Kiểm tra mỗi chu kỳ clock: `not (motor_open = '1' and motor_close = '1')` và mã LED 7 đoạn khớp `state_code` | Toàn thời gian `0 – 6611 ns` | **0 vi phạm** |

### 3.3. Giải thích & Đo đạc trên dạng sóng (Waveform)
1. **Độ trễ đường tiền xử lý nút nhấn (`btn_in` → `btn_pulse` → `state_code`)**:
   - `input_sync`: 2 chu kỳ clock (40 ns).
   - `debouncer`: `G_DEBOUNCE_CYCLES` = 5 chu kỳ ổn định (+1 chu kỳ chốt `clean_reg`).
   - `edge_detector`: 1 chu kỳ xuất xung `btn_pulse` rộng đúng **20 ns** (1 chu kỳ clock).
2. **Đo đạc thời gian dừng vật cản 1 giây (quy đổi)**:
   - Tại `t = 3530 ns`: `state_code` chuyển từ `"011"` (`ST_CLOSING`) sang `"100"` (`ST_OBSTACLE_PAUSE`), `motor_close` hạ từ `'1'` xuống `'0'`, `alarm_obstacle` lên `'1'`, `seg7_status` đổi sang `"0001100"` (`P`).
   - Trong khoảng `3530 ns – 3930 ns`, bộ đếm `u_delay_timer/cnt_reg` đếm từ `0` đến `19` (`C_DELAY_CYCLES - 1`), khi `cnt_reg = 19` thì `timer_done = '1'`.
   - Tại `t = 3930 ns`: `state_code` chuyển sang `"001"` (`ST_OPENING`), `motor_open` lên `'1'`, `alarm_obstacle` hạ xuống `'0'`.
   - Khoảng thời gian đo được: $\Delta t = 3930\text{ ns} - 3530\text{ ns} = 400\text{ ns} = 20 \times T_{\text{clk}}$ (sai số **0 chu kỳ**; tương ứng đúng **1.000000 s** khi chạy với `G_OBSTACLE_DELAY_CYCLES = 50,000,000` ở 50 MHz).

---

## Phần 4. Hướng Dẫn Demo Trực Tiếp & Câu Hỏi Vấn Đáp Ôn Tập (20%)

### 4.1. Thao tác Demo nhanh trên ModelSim & Quartus
- **Chạy mô phỏng dạng sóng trực quan trên ModelSim GUI**:
  Nháy đúp file [`sim/open_gui_wave.bat`](../sim/open_gui_wave.bat). Script tự động xử lý đường dẫn ngắn ASCII (tránh lỗi ký tự tiếng Việt của ModelSim), biên dịch, chạy mô phỏng và phân nhóm sẵn 4 nhóm tín hiệu trên cửa sổ Wave.
- **Chạy kiểm chứng dòng lệnh (Self-checking)**:
  Chạy [`sim/run_sim.bat`](../sim/run_sim.bat) để xem báo cáo `PASS = 22, FAIL = 0`.
- **Xem RTL Schematic trên Quartus Prime**:
  Mở `quartus/automatic_gate_controller.qpf` trong Quartus Prime → **Tools → Netlist Viewers → RTL Viewer**.

### 4.2. Bộ câu hỏi vấn đáp thường gặp & Gợi ý trả lời
1. **Tại sao phải dùng `input_sync` (2 tầng Flip-Flop) trước `debouncer` và FSM?**
   → Vì nút nhấn, công tắc hành trình và cảm biến là tín hiệu bất đồng bộ với `clk`. Nếu đưa trực tiếp vào logic/FSM có thể vi phạm thời gian *setup/hold* gây ra trạng thái siêu ổn định (*metastability*), làm FSM nhảy sai trạng thái.
2. **Nếu người dùng nhấn giữ nút bấm liên tục thì cổng có bị mở rồi đóng liên tục không?**
   → Không. Khối `edge_detector` chỉ tạo duy nhất 1 xung `btn_pulse` dài 1 chu kỳ clock khi phát hiện cạnh lên của `btn_clean`. Muốn thực hiện bước tiếp theo, người dùng phải nhả nút rồi nhấn lại.
3. **Cách đảm bảo không tạo Latch ngoài ý muốn trong VHDL?**
   → Tách riêng thanh ghi đồng bộ (`if rising_edge(clk)`) và khối tổ hợp; ở đầu `process` tổ hợp luôn gán giá trị mặc định cho mọi tín hiệu đầu ra/biến trạng thái kế tiếp và luôn có nhánh `when others =>` trong `case`. Thực tế tổng hợp Quartus ghi nhận **0 latch**.
4. **Cơ chế nào bảo vệ H-bridge / động cơ không bị chập mạch khi cả `motor_open` và `motor_close` cùng lên `'1'`?**
   → Hai lớp bảo vệ: (1) FSM Moore tách biệt hai trạng thái `ST_OPENING` và `ST_CLOSING`; (2) Mạch khóa chéo phần cứng (Hardware Interlock) trong `gate_datapath`: `motor_open <= ctrl_motor_open and (not ctrl_motor_close) and (not ctrl_fault)`.
5. **Nếu gặp vật cản khi đang mở (`ST_OPENING`) thì hệ thống xử lý thế nào?**
   → Theo yêu cầu bài toán, chỉ dừng 1s và đảo chiều khi gặp vật cản trong lúc **đang đóng** (`ST_CLOSING`). Khi đang mở (`ST_OPENING`), cảm biến vật cản bị bỏ qua để cửa mở hết an toàn (đã kiểm chứng ở `TC3c`).
