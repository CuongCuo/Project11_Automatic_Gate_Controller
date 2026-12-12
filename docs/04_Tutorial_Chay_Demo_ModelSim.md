# Tutorial: Hướng Dẫn Chạy Demo Mô Phỏng Trên ModelSim (Từ A–Z)

Tài liệu này hướng dẫn từng bước cách chạy mô phỏng **Project 11**, cách phóng to/đo sóng trên giao diện ModelSim và kịch bản chỉ vào các mốc thời gian quan trọng khi demo cho thầy cô.

---

## Cách 1: Chạy Demo Có Dạng Sóng (Khuyên Dùng Khi Thuyết Trình)

Đây là cách nhanh nhất — mở sẵn ModelSim GUI, biên dịch code, chạy hết 22 test case và tự động chia màu 4 nhóm sóng gọn gàng.

1. Mở thư mục [`sim/`](../sim/).
2. **Nháy đúp chuột** vào file [`open_gui_wave.bat`](../sim/open_gui_wave.bat).
3. Chờ vài giây, cửa sổ **ModelSim** sẽ tự mở lên với 2 phần chính:
   - **Transcript** (bên dưới): In toàn bộ kết quả `[PASS] TC1 ...` đến `PASS = 22, FAIL = 0`.
   - **Wave** (bên trên/phải): Hiển thị toàn bộ dạng sóng đã tô màu sẵn.

> **Lưu ý quan trọng:** Thư mục dự án có chứa tiếng Việt có dấu (`Điện tử số`). ModelSim 10.5b rất dễ lỗi nếu mở trực tiếp đường dẫn có dấu. File `.bat` đã tự động đổi sang đường dẫn ngắn ASCII (`%%~sI`) nên **hãy luôn chạy bằng `.bat`** để không bị lỗi `Failed to open`.

---

## Cách 2: Chạy Kiểm Tra Nhanh Bằng Dòng Lệnh (Không Mở Giao Diện)

Dùng khi bạn chỉ muốn kiểm tra nhanh xem code chạy đúng hết hay không (ví dụ sau khi sửa code):

1. Vào thư mục [`sim/`](../sim/) và nháy đúp [`run_sim.bat`](../sim/run_sim.bat) (hoặc chạy trong Terminal/PowerShell: `.\sim\run_sim.bat`).
2. Quan sát dòng tổng kết cuối cùng ở cửa sổ console:
   ```text
   Errors: 0, Warnings: 0
   ...
   # ** Note: === Simulation Finished: PASS = 22, FAIL = 0 ===
   ```
   Thấy **`PASS = 22, FAIL = 0`** là mọi kịch bản đều đạt 100%.

---

## Cách 3: Tự Tay Chạy Lệnh Trong ModelSim GUI (Nếu Cần Thao Tác Thủ Công)

Nếu bạn đã mở sẵn phần mềm ModelSim và muốn tự chạy script [`run_sim.do`](../sim/run_sim.do):

1. Trên thanh menu chọn **File → Change Directory...**, trỏ vào thư mục `sim/`.
   - *(Nếu báo lỗi do đường dẫn tiếng Việt, hãy chạy `open_gui_wave.bat` ở Cách 1).*
2. Chọn **Tools → Tcl → Execute Macro...** → chọn file `run_sim.do` → bấm **Open**.
3. Hoặc trong ô **Transcript** gõ trực tiếp:
   ```tcl
   do run_sim.do
   ```

---

## Hướng Dẫn Thao Tác & Đọc Cửa Sổ Sóng (Wave) Khi Demo

### 1. Phím tắt thao tác cực nhanh
Click chuột vào vùng vẽ sóng (cửa sổ **Wave**) rồi dùng các phím sau:
- Nhấn phím **`F`**: Thu gọn toàn bộ thời gian mô phỏng (`0 – 6611 ns`) vừa khít màn hình (*Zoom Full*).
- Nhấn phím **`I`** (hoặc lăn chuột khi giữ **`Ctrl`**): Phóng to (*Zoom In*) vào đoạn muốn xem.
- Nhấn phím **`O`**: Thu nhỏ (*Zoom Out*).
- **Kéo thanh Cursor (vạch đứng màu vàng):** Click vào bất kỳ vị trí nào trên sóng để đặt Cursor xem giá trị `0`/`1` ngay bên cột tên tín hiệu. Muốn đo khoảng thời gian: bấm nút **Insert Cursor** (biểu tượng thêm vạch vàng trên thanh công cụ Wave) để đặt 2 vạch, ModelSim tự hiện độ chênh lệch `Δt` ở giữa hai vạch!

### 2. Ý nghĩa 4 nhóm sóng đã chia sẵn trong `run_sim.do`

| Nhóm sóng trên Wave | Các tín hiệu bên trong | Giải thích ngắn khi chỉ lên màn hình |
| :--- | :--- | :--- |
| **1. Clock & Reset** | `clk` (vàng), `rst` (đỏ) | Xung nhịp 50 MHz (chu kỳ `20 ns`) và nút Reset ban đầu. |
| **2. External Inputs** | `btn_in`, `limit_open`, `limit_close`, `obstacle_sensor` | Tín hiệu giả lập từ nút bấm, 2 công tắc hành trình và cảm biến vật cản. |
| **3. Internal Conditioning & Timer** | `btn_sync`, `btn_clean`, `btn_pulse` (vàng), `state_reg`, `cnt_reg`, `timer_done` | Đường đi bên trong: lọc dội phím → tạo **1 xung đơn `btn_pulse`** → trạng thái FSM → bộ đếm `cnt_reg` (`0..19`). |
| **4. Outputs** | `motor_open` (xanh lá), `motor_close` (tím), `led_open`, `led_close`, `alarm_obstacle` (cam), `fault_led` (đỏ), `seg7_status`, `state_code` | Ngõ ra điều khiển motor, đèn báo, còi vật cản và LED 7 đoạn (hiển thị dạng nhị phân). |

---

## Kịch Bản 4 Mốc Thời Gian "Ăn Điểm" Khi Demo Trước Lớp

Khi phóng to (Zoom) vào từng mốc dưới đây, bạn chỉ thẳng vào sóng để giải thích:

### Mốc 1 (`0 – 450 ns`) — Reset & Chống dội phím (`TC1 – TC2`)
- **Reset (`0 – 131 ns`):** `rst` hạ từ `'1'` xuống `'0'`, `state_reg` vào `ST_CLOSED`, 2 motor tắt (`'0'`), `led_close = '1'`.
- **Chống dội (`131 – 431 ns`):** `btn_in` nhấp nháy ngắn 2–3 chu kỳ (`< 5` chu kỳ). Nhìn xuống `btn_clean` và `btn_pulse` vẫn **nằm im ở `'0'`** → chứng minh nhiễu cơ học đã bị lọc sạch.

### Mốc 2 (`900 – 1850 ns`) — Mở cửa chuẩn & Giữ nút lâu (`TC3`)
- `btn_in` được giữ mức `'1'` suốt 25 chu kỳ (`500 ns`), nhưng nhìn vào dây **`btn_pulse` (màu vàng)**: chỉ nháy lên `'1'` **đúng 1 nhịp `20 ns`** → cửa chỉ chuyển 1 lần sang `ST_OPENING`, `motor_open` (xanh lá) lên `'1'`.
- Đoạn `1200 – 1750 ns`: Dù `obstacle_sensor` bật `'1'` hay bấm `btn_in` thêm lần nữa, `motor_open` vẫn chạy đều không bị dừng/giật khi đang mở.
- Khi `limit_open` lên `'1'`, cửa dừng ở `ST_OPEN` (`motor_open` về `'0'`, `led_open` lên `'1'`).

### Mốc 3 (`3470 – 3950 ns`) — Gặp vật cản khi đang đóng & Đo đúng 1s (`TC5`) ⭐ *(Quan trọng nhất)*
1. Trước `3530 ns`: `state_reg = ST_CLOSING`, `motor_close` (tím) đang ở `'1'`.
2. Tại **`3530 ns`**: `obstacle_sensor` lên `'1'` → `motor_close` **lập tức rớt xuống `'0'`**, `alarm_obstacle` (cam) bật `'1'`, `state_reg` nhảy sang `ST_OBSTACLE_PAUSE`, `seg7_status` đổi sang `"0001100"` (chữ `P`).
3. Từ **`3530 ns` đến `3930 ns`**: `u_delay_timer/cnt_reg` đếm từ `0` đến `19` (đủ `20` chu kỳ = **`400 ns`**, đại diện cho **1 giây** thực tế), bất chấp `obstacle_sensor` đã hạ xuống `'0'` giữa chừng.
4. Tại **`3930 ns`**: `timer_done` lên `'1'` → `state_reg` tự động đảo chiều sang `ST_OPENING`, `motor_open` lên `'1'`, `alarm_obstacle` tắt về `'0'`.
   - *(Đặt 2 Cursor tại `3530 ns` và `3930 ns` để show đúng `Δt = 400 ns = 20 chu kỳ`!)*

### Mốc 4 (`5000 – 5950 ns`) — Lỗi chập 2 công tắc hành trình (`TC7`)
- Khi cả `limit_open = '1'` và `limit_close = '1'` cùng lúc:
  - Hệ thống nhảy ngay vào `ST_FAULT`, cả `motor_open` và `motor_close` đều `'0'`, `fault_led` (đỏ) bật `'1'`, `seg7_status = "0000110"` (chữ `E`).
  - Thử bấm `btn_in` khi 2 công tắc còn kẹt → vẫn giữ ở `ST_FAULT`.
  - Chỉ khi nhả lỗi (`limit_open = '0'`) **và** bấm `btn_in` xác nhận, cửa mới mở lại an toàn (`ST_OPENING`).

---

## Xử Lý Nhanh Khi Gặp Sự Cố

| Vấn đề | Nguyên nhân & Cách khắc phục |
| :--- | :--- |
| Báo lỗi `'vsim' is not recognized` | Chưa thêm thư mục `win64` (hoặc `win32aloem`) của ModelSim vào biến môi trường `PATH` của Windows, hoặc mở bằng **ModelSim** trực tiếp. |
| ModelSim báo `Failed to open` / lỗi ký tự lạ | Do mở trực tiếp đường dẫn có chữ tiếng Việt. Hãy đóng và nháy đúp lại file [`open_gui_wave.bat`](../sim/open_gui_wave.bat). |
| Sửa code xong chạy lại chưa thấy đổi | File `.bat` đã có sẵn lệnh xóa `work` và biên dịch lại (`vcom -93`), chỉ cần tắt ModelSim cũ và chạy lại `open_gui_wave.bat` (hoặc gõ `do run_sim.do` trong Transcript). |
