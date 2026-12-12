# Tóm Tắt Kiến Thức Cần Có (Dành Cho Người Mới Bắt Đầu Từ Số 0)

Tài liệu này giải thích ngắn gọn, bình dân toàn bộ kiến thức **VHDL** và **Điện tử số** dùng trong **Project 11: Bộ điều khiển cửa cuốn / cổng tự động**, giúp bạn đọc hiểu hết toàn bộ code và tự tin giải thích khi thuyết trình / vấn đáp.

---

## 1. Tư duy cốt lõi: Code VHDL khác gì code C / Python?

- Trong **C / Python**, lệnh chạy **tuần tự từng dòng** từ trên xuống dưới trên CPU.
- Trong **VHDL**, bạn không viết "phần mềm", mà đang **vẽ sơ đồ mạch điện bằng chữ**:
  - Các khối trong mạch chạy **song song cùng lúc** (giống như đèn, công tắc và động cơ trong nhà cùng hoạt động đồng thời).
  - Muốn làm việc theo trình tự thời gian (đợi 1 giây, nhớ trạng thái trước đó...), mạch cần có **nhịp đồng hồ (`clk`)** và **ô nhớ (Flip-Flop)**.

---

## 2. Từ điển VHDL siêu gọn (Chỉ cần biết 8 thứ này để đọc hiểu hết code)

| Từ khóa VHDL | Hiểu đơn giản là gì? | Ví dụ trong dự án |
| :--- | :--- | :--- |
| **`entity`** | **Cái vỏ hộp** khai báo các chân cắm vào (`in`) và ra (`out`). | `btn_in : in std_logic;` |
| **`generic`** | **Tham số cài đặt** có thể đổi nhanh mà không sửa ruột code. | `G_DELAY_CYCLES := 50000000` (chạy thật 1s; mô phỏng đổi thành `20` cho nhanh) |
| **`architecture`** | **Ruột mạch bên trong** cái vỏ hộp `entity`. | `architecture rtl of gate_fsm is ...` |
| **`signal`** | **Dây dẫn điện** hoặc **thanh ghi nhớ** nối các phần tử với nhau. | `signal btn_pulse : std_logic;` |
| **`std_logic`** | Kiểu dữ liệu 1 dây điện: `'0'` (mức thấp / tắt), `'1'` (mức cao / bật). | `motor_open <= '1';` |
| **`std_logic_vector(n downto 0)`** | **Bó dây** gồm nhiều bit gộp chung. | `seg7_status : out std_logic_vector(6 downto 0)` (bó 7 dây cho 7 thanh LED) |
| **`<=`** | Phép **nối dây / gán giá trị** cho `signal`. | `alarm_obstacle <= ctrl_alarm;` |
| **`process (...)`** | Một **cụm xử lý** bên trong mạch. Có 2 loại: chạy theo nhịp `clk` hoặc chạy ngay khi ngõ vào đổi. | `if rising_edge(clk) then` (chỉ cập nhật khi cạnh lên của đồng hồ) |

> **Mẹo nhớ:** Thấy `if rising_edge(clk) then` là biết ngay khối đó tạo ra **Flip-Flop (có nhớ, chạy đồng bộ)**. Không có `rising_edge(clk)` là **mạch tổ hợp** (chỉ gồm cổng AND/OR/MUX, không nhớ).

---

## 3. Các kiến thức Điện tử số cốt lõi trong Project 11

### 3.1. Xung nhịp (`clk`) và Thiết kế đồng bộ (Synchronous Design)
- Bo mạch FPGA dùng xung clock **50 MHz**, nghĩa là 1 giây có **50.000.000 nhịp** (1 nhịp = `20 ns`).
- Toàn bộ thanh ghi trong dự án đều chỉ đổi giá trị tại **cạnh lên** của `clk` (`rising_edge(clk)`) và dùng **Reset đồng bộ** (`if rst = '1'`).
- **Lợi ích:** Mạch chạy ổn định, không bị loạn nhịp hay lệch pha giữa các khối.

### 3.2. Bộ đồng bộ 2 tầng Flip-Flop (`input_sync.vhd`) & Chống Metastability
- **Vấn đề:** Nút nhấn, cảm biến bên ngoài bấm bất chợt, không canh theo nhịp 50 MHz. Nếu tín hiệu đổi đúng khoảnh khắc cạnh lên `clk`, Flip-Flop đầu tiên có thể bị "lơ lửng" giữa `0` và `1` (gọi là **siêu ổn định — *metastability***), dễ làm mạch hiểu sai.
- **Giải pháp:** Cho tín hiệu đi qua **2 Flip-Flop nối tiếp (`sync_ff1` → `sync_ff2`)**. Tầng 1 hứng tín hiệu và đợi ổn định trong 1 nhịp clock, tầng 2 mới xuất tín hiệu sạch cho FSM dùng.

### 3.3. Bộ chống dội phím (`debouncer.vhd`)
- **Vấn đề:** Nút bấm cơ học khi ta nhấn xuống bị lá đồng nảy lạch cạch vài mili-giây (`0-1-0-1-0-1`), làm mạch tưởng ta bấm nhiều lần.
- **Giải pháp:** Dùng bộ đếm kiểm tra. Ngõ vào phải giữ ổn định liên tục trong **20 ms** (`1.000.000` chu kỳ ở 50 MHz; khi mô phỏng thu nhỏ thành `5` chu kỳ) thì `clean_out` mới chịu đổi theo.

### 3.4. Mạch phát hiện cạnh lên (`edge_detector.vhd`)
- **Vấn đề:** Ta bấm và giữ tay trên nút trong 1 giây, nếu FSM đọc trực tiếp mức `'1'` thì cửa sẽ nhảy trạng thái liên tục (Đóng → Mở → Đóng...).
- **Giải pháp:** Lưu giá trị nút ở nhịp trước (`prev_sig`), rồi lấy `sig_in and (not prev_sig)`. Chỉ khi nhịp trước là `'0'` và nhịp này là `'1'` thì mới xuất **đúng 1 xung `btn_pulse` dài 1 chu kỳ clock (20 ns)**. Muốn bấm tiếp bắt buộc phải nhả tay ra rồi bấm lại.

### 3.5. Bộ đếm thời gian (`delay_timer.vhd`)
- Phần cứng không có hàm `sleep(1000ms)` như phần mềm.
- Muốn dừng đúng **1 giây** khi gặp vật cản, bộ đếm đếm từ `0` đến `G_DELAY_CYCLES - 1` (`49.999.999` ở 50 MHz; mô phỏng dùng `20` chu kỳ = `400 ns`). Khi chạm mốc cuối thì bật `done = '1'`.

### 3.6. Máy trạng thái hữu hạn — Moore FSM (`gate_fsm.vhd`)
- **FSM là gì?** Là cách chia hoạt động của hệ thống thành các "trạng thái" rõ ràng, mỗi lúc chỉ ở đúng 1 trạng thái:
  1. `ST_CLOSED` (`000`): Cửa đang đóng kín.
  2. `ST_OPENING` (`001`): Động cơ đang kéo cửa mở lên.
  3. `ST_OPEN` (`010`): Cửa đang mở hoàn toàn.
  4. `ST_CLOSING` (`011`): Động cơ đang hạ cửa đóng xuống.
  5. `ST_OBSTACLE_PAUSE` (`100`): Gặp vật cản khi đang đóng → dừng 1 giây + hú còi/bật đèn cảnh báo, hết 1 giây tự đảo chiều lên `ST_OPENING`.
  6. `ST_FAULT` (`101`): Lỗi vô lý (cả 2 công tắc hành trình trên & dưới cùng bật `'1'`) → ngắt hết động cơ, bật đèn lỗi chờ sửa + bấm nút xác nhận.
- **Tại sao gọi là Moore FSM?** Vì **ngõ ra chỉ phụ thuộc vào trạng thái hiện tại** (`state_reg`), không phụ thuộc trực tiếp vào ngõ vào. Nhờ vậy ngõ ra rất sạch, không bị chập chờn theo nhiễu ngõ vào.
- **Cấu trúc 2 Process:**
  - *Process 1 (đồng bộ):* Nhớ `state_reg <= next_state` mỗi cạnh lên `clk`.
  - *Process 2 (tổ hợp):* Tính `next_state` và các lệnh `ctrl_*`.

### 3.7. Tách Control Unit & Datapath (`gate_fsm` vs `gate_datapath`)
- **Control Unit (`gate_fsm`):** Là "bộ não" — chỉ quyết định trạng thái và phát tín hiệu lệnh (`ctrl_motor_open`, `ctrl_timer_en`...).
- **Datapath (`gate_datapath`):** Là "chân tay" — thực thi việc đếm thời gian (`delay_timer`), khóa an toàn động cơ, bật tắt đèn LED và giải mã LED 7 đoạn.

### 3.8. Latch là gì và vì sao phải tránh?
- **Latch** là phần tử nhớ không mong muốn, rất dễ gây lỗi thời gian (timing) trên FPGA.
- Trong `process` tổ hợp (không có `rising_edge(clk)`), nếu viết `if` mà thiếu `else` hoặc `case` thiếu `when others`, trình biên dịch sẽ tự tạo Latch để "nhớ tạm" giá trị cũ.
- **Cách code dự án phòng tránh Latch (đã đạt 0 Latch trên Quartus):**
  1. Luôn gán giá trị mặc định cho **toàn bộ** ngõ ra và `next_state` ngay đầu `process` tổ hợp.
  2. Luôn có nhánh `when others =>` trong lệnh `case`.

### 3.9. Khóa chéo an toàn (Hardware Interlock) & LED 7 đoạn
- **Khóa chéo trong `gate_datapath.vhd`:**
  ```vhdl
  motor_open  <= ctrl_motor_open  and (not ctrl_motor_close) and (not ctrl_fault);
  motor_close <= ctrl_motor_close and (not ctrl_motor_open)  and (not ctrl_fault);
  ```
  Dù có sự cố gì, không bao giờ hai dây `motor_open` và `motor_close` cùng lên `'1'` (tránh cháy mạch cầu H / chập động cơ).
- **LED 7 đoạn (`seg7_status`):** Loại **tích cực mức thấp (Active-Low)** dùng trên kit FPGA (như DE10/Cyclone V) — bit `'0'` là **sáng**, bit `'1'` là **tắt**, theo thứ tự 7 thanh `gfedcba` hiển thị chữ: `C` (Closed), `U` (Up/Opening), `O` (Open), `d` (Down/Closing), `P` (Pause), `E` (Error).

---

## 4. Luồng đi của tín hiệu từ lúc bấm nút tới khi cửa chạy

```text
[Nút bấm ngoài (btn_in)]
   ──► input_sync (đồng bộ 2 tầng FF cho sạch nhịp)
   ──► debouncer (lọc rung cơ học 20 ms)
   ──► edge_detector (tạo 1 xung btn_pulse duy nhất)
   ──► gate_fsm (quyết định chuyển trạng thái & bật lệnh ctrl_*)
   ──► gate_datapath (chạy timer / khóa chéo motor / bật LED & 7-seg)
   ──► [Động cơ mở/đóng & Đèn hiển thị]
```

---

## 5. Testbench (`tb_automatic_gate.vhd`) là gì?

- Mạch thật (`rtl/*.vhd`) chỉ mô tả phần cứng, chưa tự có nút bấm hay đồng hồ để chạy thử trên máy tính.
- **Testbench** là file mô phỏng tạo ra xung `clk` giả lập, giả vờ bấm nút (`btn_in <= '1'`), giả vờ có vật cản (`obstacle_sensor <= '1'`), rồi **tự kiểm tra (`check_cond`)** xem mạch trả lời đúng hay sai:
  - Kết quả chạy tự động đạt **`PASS = 22, FAIL = 0`**.
  - Tiến trình `p_invariant` chạy song song **mỗi chu kỳ clock** để đảm bảo không bao giờ 2 motor cùng bật và LED 7 đoạn luôn khớp trạng thái.
- **Cách chạy lại kiểm tra:** Chạy file `sim/run_sim.bat` (xem kết quả chữ) hoặc `sim/open_gui_wave.bat` (xem dạng sóng trên ModelSim).

---

## 6. Bộ câu hỏi vấn đáp nhanh (Trả lời gọn 2–3 câu là ăn điểm)

1. **Tại sao phải dùng `input_sync` (2 Flip-Flop)?**
   > Vì nút bấm và cảm biến bên ngoài là tín hiệu bất đồng bộ với xung clock 50 MHz. Cho đi qua 2 tầng Flip-Flop giúp triệt tiêu hiện tượng siêu ổn định (*metastability*), tránh FSM bị nhảy sai trạng thái.
2. **Nếu giữ lì nút bấm 5 giây thì cửa có mở rồi đóng liên tục không?**
   > Không. Vì sau `debouncer` có khối `edge_detector` chỉ tạo đúng 1 xung `btn_pulse` rộng 1 chu kỳ clock tại thời điểm bắt đầu nhấn. Muốn chuyển trạng thái tiếp theo phải nhả nút rồi nhấn lại.
3. **Code làm thế nào để không bị tạo Latch?**
   > Em tách riêng phần nhớ đồng bộ (`rising_edge(clk)`) và phần tổ hợp; trong phần tổ hợp luôn gán giá trị mặc định ở đầu `process` và luôn có `when others` trong `case`. Tổng hợp Quartus báo **0 Latch**.
4. **Cơ chế an toàn nào bảo vệ động cơ không bị chập 2 chiều?**
   > Có 2 lớp bảo vệ: (1) FSM Moore tách riêng trạng thái `ST_OPENING` và `ST_CLOSING`; (2) Trong `gate_datapath` có mạch khóa chéo phần cứng (`and not`) cấm tuyệt đối `motor_open` và `motor_close` cùng bằng `'1'`.
5. **Khi đang mở cửa mà gặp vật cản thì sao?**
   > Mạch chỉ dừng 1 giây và tự đảo chiều khi gặp vật cản lúc **đang đóng** (`ST_CLOSING`) để tránh kẹp người/vật. Khi đang mở (`ST_OPENING`), vật cản bị bỏ qua để cửa mở lên an toàn.
6. **Tại sao trong Testbench `G_DEBOUNCE_CYCLES = 5` và `G_OBSTACLE_DELAY_CYCLES = 20` khác với code chính (`1.000.000` và `50.000.000`)?**
   > Vì chạy mô phỏng 50 triệu chu kỳ sẽ rất chậm và khó nhìn trên dạng sóng. Nhờ dùng `generic`, Testbench truyền giá trị thu nhỏ (`5` và `20` chu kỳ) để kiểm tra đúng bản chất logic mà vẫn chạy xong trong tích tắc.
