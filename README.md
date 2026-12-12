# Project 11: Bộ Điều Khiển Cửa Cuốn / Cổng Tự Động Thông Minh (Automatic Gate Controller)

Thư mục dự án Term Project 11 môn Điện tử số (`2627I_UET.ECE2059_4`), tổ chức đầy đủ theo 4 tiêu chí chấm điểm:

## Cấu trúc thư mục
- `docs/`
  - `01_Kien_Truc_He_Thong.md` — Sơ đồ khối (Block Diagram), phân chia Datapath & Control Unit, Biểu đồ trạng thái (State Diagram), bảng chuyển trạng thái & thông số định thời.
  - `02_Bao_Cao_Term_Project_PJ11.md` — Báo cáo hoàn chỉnh kèm số liệu tổng hợp Quartus, kết quả mô phỏng ModelSim, đo đạc dạng sóng và câu hỏi vấn đáp.
  - `03_Tom_Tat_Kien_Thuc_Can_Co.md` — Tóm tắt kiến thức VHDL & Điện tử số từ cơ bản (dễ đọc, dễ hiểu cho người mới bắt đầu).
  - `04_Tutorial_Chay_Demo_ModelSim.md` — Hướng dẫn từng bước chạy demo trên ModelSim, phím tắt xem sóng và kịch bản 4 mốc thời gian thuyết trình.
- `rtl/` — Mã nguồn VHDL chuẩn đồng bộ, phân cấp cấu trúc (Structural/Hierarchical), 0 latch:
  - `input_sync.vhd` — Bộ đồng bộ 2 tầng FF chống metastability.
  - `debouncer.vhd` — Bộ lọc chống dội phím đồng bộ.
  - `edge_detector.vhd` — Mạch phát hiện cạnh lên tạo xung đơn 1 clock.
  - `delay_timer.vhd` — Bộ định thời trễ 1 giây (Datapath).
  - `gate_fsm.vhd` — Khối điều khiển Moore FSM 6 trạng thái (`ST_CLOSED`, `ST_OPENING`, `ST_OPEN`, `ST_CLOSING`, `ST_OBSTACLE_PAUSE`, `ST_FAULT`).
  - `gate_datapath.vhd` — Khối Datapath tích hợp `delay_timer`, khóa chéo an toàn động cơ và giải mã LED 7 đoạn.
  - `automatic_gate_top.vhd` — Top-level Structural Entity.
- `tb/`
  - `tb_automatic_gate.vhd` — Testbench tự động kiểm chứng 22 kịch bản (bao gồm mọi corner case) và giám sát bất biến mỗi chu kỳ clock.
- `sim/`
  - `open_gui_wave.bat` — Mở ModelSim GUI, biên dịch, chạy mô phỏng và hiển thị sẵn các nhóm sóng (dùng 8.3 short path để tương thích đường dẫn tiếng Việt).
  - `run_sim.bat` — Chạy mô phỏng dòng lệnh tự động (`PASS = 22, FAIL = 0`).
  - `run_sim.do` — Script TCL cho ModelSim.
  - `transcript.log` — Kết quả chạy mô phỏng thực tế.
- `quartus/`
  - `automatic_gate_controller.qpf` & `.qsf` — Project Quartus Prime (Cyclone V) cho `automatic_gate_top`.
  - `run_synth.bat` — Chạy Analysis & Synthesis (`quartus_map`).
  - `output_files/automatic_gate_controller.map.rpt` — Báo cáo tổng hợp (0 errors, 0 latches, 63 registers, 101 ALUTs).
