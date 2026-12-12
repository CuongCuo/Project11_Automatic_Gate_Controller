# Thiết Kế Kiến Trúc Hệ Thống — Đề tài 11: Bộ Điều Khiển Cửa Cuốn / Cổng Tự Động Thông Minh (Automatic Gate Controller)

## 1. Tổng quan yêu cầu kỹ thuật
Hệ thống điều khiển động cơ đóng/mở cửa cuốn (hoặc cổng tự động) thông qua **01 nút nhấn duy nhất** (`btn_in`) theo chu trình tuần tự:
> **Đóng (`CLOSED`) → Đang mở (`OPENING`) → Mở hoàn toàn (`OPEN`) → Đang đóng (`CLOSING`) → Đóng (`CLOSED`)**

Các cơ chế an toàn và xử lý ngoại lệ tích hợp:
- **Chống dội phím & Phát hiện cạnh xung**: Loại bỏ nhiễu cơ học của nút nhấn (`debouncer`) và chỉ xuất 01 xung kích hoạt duy nhất dài 1 chu kỳ clock cho mỗi lần nhấn (`edge_detector`), tránh nhảy liên tục khi giữ nút.
- **Đồng bộ hóa ngõ vào (2-FF Synchronizer)**: Khử hiện tượng siêu ổn định (*metastability*) cho tất cả các tín hiệu bất đồng bộ từ bên ngoài (`btn_in`, `limit_open`, `limit_close`, `obstacle_sensor`).
- **02 Công tắc hành trình**: Giới hạn trên (`limit_open`) dừng động cơ khi mở hoàn toàn; giới hạn dưới (`limit_close`) dừng động cơ khi đóng hoàn toàn.
- **Cảm biến vật cản khi đang đóng**: Khi cổng đang ở trạng thái `CLOSING` mà phát hiện vật cản (`obstacle_sensor = '1'`), hệ thống lập tức ngắt động cơ, kích hoạt cảnh báo, **dừng an toàn đúng 1 giây** (`OBSTACLE_PAUSE`), sau đó **tự động đảo chiều mở ngược lại** (`OPENING`) cho đến khi chạm giới hạn trên.
- **Phát hiện lỗi cảm biến hành trình (`FAULT`)**: Nếu đồng thời `limit_open = '1'` và `limit_close = '1'` (trạng thái bất khả thi về mặt vật lý), hệ thống ngắt toàn bộ động cơ, bật đèn báo lỗi `fault_led` và giữ an toàn cho tới khi hết lỗi và có xác nhận nút nhấn hoặc Reset.

---

## 2. Sơ đồ khối tổng quát (Block Diagram) & Phân chia Datapath – Control Unit

Hệ thống được thiết kế theo mô hình phân cấp (**Structural / Hierarchical Modeling**), tách biệt rõ **Khối xử lý tín hiệu vào (Input Conditioning)**, **Khối điều khiển trung tâm (Control Unit / FSM)** và **Khối đường dữ liệu & chấp hành (Datapath)**.

```mermaid
flowchart LR
    subgraph EXT["Tín hiệu bên ngoài (External I/O)"]
        CLK["clk (50 MHz)"]
        RST["rst (Sync Reset)"]
        BTN["btn_in"]
        LO["limit_open"]
        LC["limit_close"]
        OBS["obstacle_sensor"]
    end

    subgraph INP["1. Khối Tiền Xử Lý Ngõ Vào (Input Conditioning)"]
        SYNC["input_sync (x4)<br/>2-FF Synchronizers"]
        DEB["debouncer<br/>Bộ đếm chống dội"]
        EDGE["edge_detector<br/>Phát hiện cạnh lên"]
        BTN --> SYNC --> DEB --> EDGE
        LO --> SYNC
        LC --> SYNC
        OBS --> SYNC
    end

    subgraph CTRL["2. Khối Điều Khiển (Control Unit)"]
        FSM["gate_fsm<br/>Moore FSM 6 trạng thái"]
    end

    subgraph DP["3. Khối Dữ Liệu & Chấp Hành (Datapath)"]
        TMR["delay_timer<br/>Bộ đếm trễ 1 giây"]
        ILK["Safety Interlock &<br/>Output Registers"]
        SEG["7-Segment Decoder<br/>(C / U / O / d / P / E)"]
    end

    subgraph OUT["Ngõ ra chấp hành"]
        MO["motor_open"]
        MC["motor_close"]
        LED["led_open / led_close<br/>alarm_obstacle / fault_led"]
        S7["seg7_status[6:0]"]
    end

    EDGE -- "btn_pulse" --> FSM
    SYNC -- "limit_open_s<br/>limit_close_s<br/>obstacle_s" --> FSM
    TMR -- "timer_done" --> FSM

    FSM -- "ctrl_timer_en<br/>ctrl_timer_clr" --> TMR
    FSM -- "ctrl_motor_open<br/>ctrl_motor_close<br/>ctrl_alarm / ctrl_fault<br/>ctrl_state_code" --> ILK
    FSM -- "ctrl_state_code" --> SEG

    ILK --> MO
    ILK --> MC
    ILK --> LED
    SEG --> S7
```

### Phân nhiệm chi tiết giữa Control Unit (FSM) và Datapath

| Khối | Thành phần con | Chức năng chính | Tín hiệu giao tiếp |
| :--- | :--- | :--- | :--- |
| **Input Conditioning** | `input_sync` (x4), `debouncer`, `edge_detector` | Đồng bộ 2 tầng FF, lọc dội phím cơ học, tạo xung đơn 1 clock `btn_pulse` | Vào: `btn_in`, `limit_open`, `limit_close`, `obstacle_sensor`<br/>Ra: `btn_pulse`, `limit_open_s`, `limit_close_s`, `obstacle_s` |
| **Control Unit (FSM)** | `gate_fsm` | Quản lý trạng thái chu trình cửa cuốn, xử lý ngắt vật cản & lỗi hành trình | Vào: `btn_pulse`, `limit_open_s`, `limit_close_s`, `obstacle_s`, `timer_done`<br/>Ra: `ctrl_motor_open`, `ctrl_motor_close`, `ctrl_timer_en`, `ctrl_timer_clr`, `ctrl_alarm`, `ctrl_fault`, `ctrl_state_code` |
| **Datapath** | `delay_timer`, `gate_datapath` (Interlock + Output Regs + 7-Seg Decoder) | Đếm chính xác 1 giây trễ, khóa chéo phần cứng (Interlock) cấm 2 chiều motor bật cùng lúc, giải mã LED 7 đoạn & xuất ngõ ra đồng bộ | Vào: các tín hiệu `ctrl_*` từ FSM<br/>Ra: `timer_done` (về FSM), `motor_open`, `motor_close`, các LED, `seg7_status` |

---

## 3. Biểu đồ trạng thái FSM (State Diagram)

FSM sử dụng mô hình **Moore** (ngõ ra điều khiển chỉ phụ thuộc vào trạng thái hiện tại, đảm bảo không bị nhiễu chuyển mạch tức thời từ ngõ vào), gồm 6 trạng thái mã hóa 3-bit (`state_code`):

```mermaid
stateDiagram-v2
    [*] --> ST_CLOSED : rst = '1'

    ST_CLOSED --> ST_FAULT : limit_open_s & limit_close_s
    ST_CLOSED --> ST_OPEN : btn_pulse & limit_open_s
    ST_CLOSED --> ST_OPENING : btn_pulse & ~limit_open_s

    ST_OPENING --> ST_FAULT : limit_open_s & limit_close_s
    ST_OPENING --> ST_OPEN : limit_open_s

    ST_OPEN --> ST_FAULT : limit_open_s & limit_close_s
    ST_OPEN --> ST_CLOSED : btn_pulse & limit_close_s
    ST_OPEN --> ST_CLOSING : btn_pulse & ~limit_close_s

    ST_CLOSING --> ST_FAULT : limit_open_s & limit_close_s
    ST_CLOSING --> ST_OBSTACLE_PAUSE : obstacle_s = '1'
    ST_CLOSING --> ST_CLOSED : limit_close_s = '1' & obstacle_s = '0'

    ST_OBSTACLE_PAUSE --> ST_FAULT : limit_open_s & limit_close_s
    ST_OBSTACLE_PAUSE --> ST_OPEN : timer_done & limit_open_s
    ST_OBSTACLE_PAUSE --> ST_OPENING : timer_done & ~limit_open_s

    ST_FAULT --> ST_OPENING : ~(limit_open_s & limit_close_s) & btn_pulse
```

### Bảng chuyển trạng thái và ngõ ra điều khiển

| Trạng thái hiện tại | `state_code` | `motor_open` | `motor_close` | `timer_en` | `alarm` | `fault` | LED 7 đoạn | Điều kiện chuyển trạng thái tiếp theo (theo thứ tự ưu tiên) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **`ST_CLOSED`** | `000` | `0` | `0` | `0` | `0` | `0` | **`C`** (`1000110`) | 1. `limit_open_s='1' and limit_close_s='1'` → `ST_FAULT`<br/>2. `btn_pulse='1' and limit_open_s='1'` → `ST_OPEN`<br/>3. `btn_pulse='1'` → `ST_OPENING` |
| **`ST_OPENING`** | `001` | `1` | `0` | `0` | `0` | `0` | **`U`** (`1000001`) | 1. `limit_open_s='1' and limit_close_s='1'` → `ST_FAULT`<br/>2. `limit_open_s='1'` → `ST_OPEN` |
| **`ST_OPEN`** | `010` | `0` | `0` | `0` | `0` | `0` | **`O`** (`1000000`) | 1. `limit_open_s='1' and limit_close_s='1'` → `ST_FAULT`<br/>2. `btn_pulse='1' and limit_close_s='1'` → `ST_CLOSED`<br/>3. `btn_pulse='1'` → `ST_CLOSING` |
| **`ST_CLOSING`** | `011` | `0` | `1` | `0` | `0` | `0` | **`d`** (`0100001`) | 1. `limit_open_s='1' and limit_close_s='1'` → `ST_FAULT`<br/>2. `obstacle_s='1'` → `ST_OBSTACLE_PAUSE`<br/>3. `limit_close_s='1'` → `ST_CLOSED` |
| **`ST_OBSTACLE_PAUSE`** | `100` | `0` | `0` | `1` | `1` | `0` | **`P`** (`0001100`) | 1. `limit_open_s='1' and limit_close_s='1'` → `ST_FAULT`<br/>2. `timer_done='1' and limit_open_s='1'` → `ST_OPEN`<br/>3. `timer_done='1'` → `ST_OPENING` |
| **`ST_FAULT`** | `101` | `0` | `0` | `0` | `0` | `1` | **`E`** (`0000110`) | 1. Khi hết lỗi kép (`not(limit_open_s and limit_close_s)`) và người dùng xác nhận `btn_pulse='1'` → `ST_OPENING` (hoặc `ST_OPEN` nếu `limit_open_s='1'`). Reset `rst='1'` luôn đưa về `ST_CLOSED`. |

---

## 4. Đặc tả giao diện cổng vào/ra (`automatic_gate_top`)

| Tên cổng | Hướng | Kiểu dữ liệu | Mô tả chức năng |
| :--- | :---: | :--- | :--- |
| `clk` | `in` | `std_logic` | Xung nhịp hệ thống đồng bộ (mặc định 50 MHz) |
| `rst` | `in` | `std_logic` | Reset đồng bộ tích cực mức cao (`'1'` đưa về `ST_CLOSED`) |
| `btn_in` | `in` | `std_logic` | Nút nhấn điều khiển duy nhất (tích cực mức cao) |
| `limit_open` | `in` | `std_logic` | Công tắc hành trình giới hạn trên (`'1'` khi mở hoàn toàn) |
| `limit_close` | `in` | `std_logic` | Công tắc hành trình giới hạn dưới (`'1'` khi đóng hoàn toàn) |
| `obstacle_sensor` | `in` | `std_logic` | Cảm biến vật cản (`'1'` khi phát hiện vật cản) |
| `motor_open` | `out` | `std_logic` | Lệnh chạy động cơ mở cổng (`'1'` = chạy) |
| `motor_close` | `out` | `std_logic` | Lệnh chạy động cơ đóng cổng (`'1'` = chạy) |
| `led_open` | `out` | `std_logic` | Đèn báo trạng thái Mở / Đang mở |
| `led_close` | `out` | `std_logic` | Đèn báo trạng thái Đóng / Đang đóng |
| `alarm_obstacle` | `out` | `std_logic` | Còi / Đèn cảnh báo dừng vật cản (tích cực trong 1s dừng) |
| `fault_led` | `out` | `std_logic` | Đèn báo lỗi công tắc hành trình |
| `seg7_status` | `out` | `std_logic_vector(6 downto 0)` | LED 7 đoạn (`gfedcba`, tích cực mức thấp): `C`, `U`, `O`, `d`, `P`, `E` |
| `state_code` | `out` | `std_logic_vector(2 downto 0)` | Mã trạng thái FSM phục vụ quan sát waveform & kiểm chứng |

---

## 5. Tính toán thông số thời gian (Timing Calculations)
Với tần số xung nhịp chuẩn FPGA `f_clk = 50 MHz` (`T_clk = 20 ns`):
- **Thời gian chống dội phím (20 ms)**:
  $$N_{\text{debounce}} = 50 \times 10^6 \times 0.02 = 1{,}000{,}000 \text{ chu kỳ}$$
- **Thời gian trễ an toàn khi gặp vật cản (1.0 s)**:
  $$N_{\text{delay}} = 50 \times 10^6 \times 1.0 = 50{,}000{,}000 \text{ chu kỳ}$$

> **Lưu ý khi mô phỏng (Testbench)**: Kiến trúc sử dụng `generic` (`G_DEBOUNCE_CYCLES`, `G_OBSTACLE_DELAY_CYCLES`) để khi tổng hợp phần cứng chạy đúng 20 ms và 1.0 s ở 50 MHz, còn trong mô phỏng Testbench có thể thu nhỏ tỷ lệ (ví dụ `G_DEBOUNCE_CYCLES = 5`, `G_OBSTACLE_DELAY_CYCLES = 20`) nhằm kiểm chứng chính xác từng chu kỳ clock mà không làm nặng bộ nhớ waveform.
