# G05 -- T05: Immediate Generator and EX-Stage Assembly

**Project documentation:** RTL, behavioural verification, ZCU104 FPGA
implementation, and standalone SKY130A ASIC physical-design study.

**Group:** G05\
**Task:** 05 -- Immediate Generator and EX-Stage Assembly\
**Member:** Pranay Kumar Roy (250102073)

------------------------------------------------------------------------

## 1. Files

  ----------------------------------------------------------------------------
  Path                                     Description
  ---------------------------------------- -----------------------------------
  `rtl/immgen.v`                           Combinational immediate generator
                                           for the six supported immediate
                                           formats.

  `rtl/ex_opsel.v`                         Selects EX-stage operands from
                                           forwarded register values, PC,
                                           immediate, constant four, or zero.

  `rtl/ex_stage.v`                         EX-stage wrapper integrating
                                           forwarding, operand selection, ALU,
                                           branch unit, M-unit, result
                                           selection, and exception handling.

  `tb/tb_immgen.v`                         Self-checking testbench for
                                           immediate generation.

  `tb/tb_ex_opsel.v`                       Self-checking testbench for EX
                                           operand selection.

  `tb/tb_ex_stage.v`                       Self-checking integration testbench
                                           for the EX-stage wrapper.

  `tb/tb_ex_stage_timing.v`                Additional testbench for the
                                           handbook ADD → MUL → BEQ timing
                                           demonstration.

  `tb/stubs/ex_stage_dependency_stubs.v`   Temporary local stubs used when
                                           neighbouring-group dependencies
                                           were unavailable.

  `include/rv16_defs.vh`                   Shared project definitions header;
                                           use the coordinator-provided
                                           authoritative version for final
                                           integration.

  `doc/G05_wave.png`                       Waveform screenshot for the Task 05
                                           timing sequence.
  ----------------------------------------------------------------------------

The paths above describe the intended project layout. Adjust them if the
submitted archive uses different directory names.

## 2. Ports

### 2.1 `immgen`

  Port           Direction   Width Description
  ------------ ----------- ------- -----------------------------------------
  `inst`                in      32 Instruction word (`id_inst`).
  `imm_type`            in       3 Immediate format selector from control.
  `imm`                out      16 Generated immediate (`id_imm`).

### 2.2 `ex_opsel`

  ---------------------------------------------------------------------------------------------------------------------------
  Port                       Direction                Width Description
  --------------- -------------------- -------------------- -----------------------------------------------------------------
  `a_sel`                           in                    2 `ex_ctrl[`C_A_SEL\]`. | |`b_sel`| in | 2 |`ex_ctrl\[`C_B_SEL]`.

  `rs1_val`                         in                   16 Forwarded RS1 value.

  `rs2_val`                         in                   16 Forwarded RS2 value.

  `pc`                              in                   16 Current EX-stage PC (`ex_pc`).

  `imm`                             in                   16 Immediate from ID/EX (`ex_imm`).

  `op_a`                           out                   16 ALU operand A.

  `op_b`                           out                   16 ALU operand B.
  ---------------------------------------------------------------------------------------------------------------------------

### 2.3 `ex_stage`

  -----------------------------------------------------------------------------
  Port                           Direction                Width Description
  ------------------- -------------------- -------------------- ---------------
  `clk`, `rst`                          in               1 each Clock and reset
                                                                for the M-unit.

  `ex_valid`                            in                    1 Valid
                                                                instruction in
                                                                EX.

  `ex_pc`                               in                   16 Program counter
                                                                of the EX
                                                                instruction.

  `ex_ctrl`                             in                   30 Decoded control
                                                                bundle.

  `ex_imm`                              in                   16 Immediate
                                                                carried from
                                                                ID/EX.

  `ex_rs1_data`,                        in              16 each Register-file
  `ex_rs2_data`                                                 operands read
                                                                in ID.

  `ex_rs1`, `ex_rs2`                    in               4 each Source register
                                                                indices.

  `ex_pred_taken`                       in                    1 Branch
                                                                prediction made
                                                                in IF.

  `ex_exc_in`                           in                    1 Exception
                                                                carried with
                                                                the
                                                                instruction.

  `ex_exc_cause_in`                     in                    4 Incoming
                                                                exception
                                                                cause.

  `ex_exc_tval_in`                      in                   16 Incoming
                                                                exception trap
                                                                value.

  `mem_rd`, `wb_rd`                     in               4 each MEM/WB
                                                                destination
                                                                register
                                                                indices.

  `mem_rf_wen`,                         in               1 each MEM/WB
  `wb_rf_wen`                                                   register-file
                                                                write enables.

  `mem_result`,                         in              16 each MEM/WB
  `wb_wdata`                                                    forwarding
                                                                data.

  `ex_advance`,                         in               1 each Advance or
  `ex_kill`                                                     discard the EX
                                                                instruction.

  `ex_result`                          out                   16 ALU or M-unit
                                                                result.

  `ex_store_data`                      out                   16 Forwarded RS2
                                                                value for
                                                                store.

  `ex_redirect`                        out                    1 Branch
                                                                misprediction
                                                                redirect
                                                                indication.

  `ex_redirect_pc`                     out                   16 Redirect target
                                                                PC.

  `md_stall`                           out                    1 M-unit busy
                                                                indication.

  `ex_exc`                             out                    1 Merged
                                                                exception
                                                                indication.

  `ex_exc_cause`                       out                    4 Merged
                                                                exception
                                                                cause.

  `ex_exc_tval`                        out                   16 Merged
                                                                exception trap
                                                                value.

  `bht_upd_en`                         out                    1 BHT update
                                                                enable.

  `bht_upd_pc`                         out                   16 PC associated
                                                                with BHT
                                                                update.

  `bht_upd_taken`                      out                    1 Actual
                                                                branch-taken
                                                                value for BHT
                                                                update.
  -----------------------------------------------------------------------------

## 3. Design

### 3.1 Block-level organisation

``` text
ID/EX inputs
    |
    +--> Forwarding unit (RF / WB / MEM selection)
    |          |
    |          +--> RS1 forwarding mux ----+
    |          +--> RS2 forwarding mux ----+--> EX operand selector
    |                                               |
    |                                      +--------+--------+
    |                                      |                 |
    |                                     ALU           Branch unit
    |                                      |                 |
    |                                      +--------+--------+
    |                                               |
    |                                           ALU result
    |
    +--> Forwarded RS1 / RS2 ------------------> M-unit
                                                    |
                                            M-unit result
                                                    |
                                      Result select (MD / ALU)
                                                    |
                                  ex_result / redirect / exception
```

### 3.2 Immediate generator (`immgen`)

The immediate generator is combinational. It selects `IMM_I`, `IMM_S`,
`IMM_B`, `IMM_U`, `IMM_J`, or `IMM_Z` using `imm_type`, assembles the
selected instruction fields into a 16-bit output, and returns zero for
undefined encodings.

**Specification note:** The handbook's written B-type concatenation
appears to have a width/sign-extension ambiguity compared with the
16-bit output. The current RTL and local reference test use four
sign-copy bits. Confirm the intended interpretation against the
coordinator's / G23 reference model before final sign-off.

### 3.3 EX operand selector (`ex_opsel`)

Operand A selects forwarded RS1, PC, or zero. Operand B selects
forwarded RS2, the immediate, constant four, or zero. Default
assignments drive outputs for unsupported selector encodings and prevent
latch inference.

### 3.4 EX-stage wrapper (`ex_stage`)

The wrapper selects forwarded RS1 and RS2 values from RF, WB, or MEM.
MEM forwarding has priority over WB when both sources match. The
selected values feed the operand selector, ALU, branch unit, and M-unit.
Forwarded RS2 is exported as `ex_store_data`.

The result selection is
`ex_result = (MD enabled) ? M-unit result : ALU result`. Incoming
exceptions suppress branch side effects and take priority over a
branch-generated misaligned-target exception.

## 4. Verification

The testbenches were run using **Vivado 2026.2 XSim behavioural
simulation**.

A Makefile-based `make test` target was not configured in the working
Vivado project. The results below are from the corresponding XSim runs.

  -----------------------------------------------------------------------
  Test ID                 What it checks          Result
  ----------------------- ----------------------- -----------------------
  T05-1                   Immediate formats,      PASS reported; B-type
                          sign-bit cases,         interpretation requires
                          walking-one patterns,   confirmation.
                          randomized instruction  
                          words.                  

  T05-2                   EX operand selector     PASS; 16 selector
                          combinations and        encodings exercised
                          defaults.               locally.

  T05-3                   RF/WB/MEM operand       PASS against local
                          sourcing, MEM priority, dependency stubs.
                          x0 and disabled         
                          write-enable cases.     

  T05-4                   JAL/JALR link address   PASS against local
                          and redirect target.    dependency stubs.

  T05-5                   CSR register/immediate  PASS against local
                          operand forms.          dependency stubs.

  T05-6                   Store data uses         PASS against local
                          forwarded RS2.          dependency stubs.

  T05-7                   MUL/DIV stall, stable   PASS against simplified
                          result while            local M-unit stub.
                          `ex_advance=0`, and     
                          abort on `ex_kill`.     

  T05-8                   Incoming exception      PASS for
                          priority and            incoming-exception
                          preservation of         priority; independent
                          cause/tval.             branch-generated
                                                  misaligned-target case
                                                  remains open.
  -----------------------------------------------------------------------

The EX-stage testbench reported `ALL TESTS PASSED` for T05-3 through
T05-8. These results validate the wrapper against the local stub
contracts, not the final neighbouring-group modules.

## 5. Synthesis (out of context, Zynq UltraScale+ ZCU104, 50 MHz)

The `ex_stage` wrapper was synthesized and implemented out of context
with **Zynq UltraScale+ ZCU104** selected as the target, using FPGA part
**`xczu7ev-ffvc1156-2-e`** and a **20.000 ns clock period (50 MHz)**.
The coordinator specified ZCU104 as the target. These are preliminary
results using local dependency stubs, not full-core results.

### Post-implementation resource utilization

  -----------------------------------------------------------------------
  Resource                     Used          Available        Utilization
  -------------- ------------------ ------------------ ------------------
  CLB LUTs                      878            230,400              0.38%

  CLB registers                  20            460,800     0.004% (Vivado
  (FF)                                                  display rounds to
                                                                   0.00%)

  DSPs                            1              1,728              0.06%

  Bonded IOBs                   248                360             68.89%

  CARRY8                        102             28,800              0.35%

  CLBs                          150             28,800              0.52%

  BUFGCE                          1                208              0.48%
  -----------------------------------------------------------------------

### Hierarchy breakdown

  Module               CLB LUTs   CLB registers   CARRY8   CLBs   DSPs
  ------------------ ---------- --------------- -------- ------ ------
  `u_alu`                   113               0        4     22      0
  `u_branch`                 89               0        4     17      0
  `u_muldiv`                674              20       94    116      1
  `ex_stage` total          878              20      102    150      1

**IOB interpretation:** The 248 bonded IOB count is caused by
synthesizing `ex_stage` as a standalone top-level block, exposing its
many interface ports as external connections. The IOB percentage is not
a measure of internal logic use and should not be interpreted as a
pin-capacity failure for the integrated processor.

### Implemented timing summary

  Metric                                Post-route result
  ---------------------------------- --------------------
  Clock period                         20.000 ns (50 MHz)
  Worst setup slack (WNS)                      +18.749 ns
  Total setup negative slack (TNS)               0.000 ns
  Worst hold slack (WHS)                        +0.062 ns
  Total hold slack (THS)                         0.000 ns
  Worst pulse-width slack (WPWS)                +9.725 ns
  Setup failing endpoints                               0
  Hold failing endpoints                                0
  Pulse-width failing endpoints                         0

Vivado reported: **"All user specified timing constraints are met."**

### Worst setup path at 50 MHz

  Attribute           Value
  ------------------- --------------------------------------------
  Path group / type   `clk` / Setup (Max at Slow Process Corner)
  Startpoint          `u_muldiv/done_reg/C`
  Endpoint            `u_muldiv/result_reg[7]/CE`
  Data path delay     1.059 ns
  Logic delay         0.130 ns
  Routing delay       0.929 ns
  Logic levels        1 (LUT4)
  Slack               +18.749 ns
  Clock requirement   20.000 ns

The path begins at the `done_reg` flip-flop in the local M-unit stub and
ends at the clock-enable pin of `result_reg[7]`. Routing accounts for
approximately 87.7% of the reported data-path delay. The path is
specific to the local M-unit stub and may change after integration with
the official M-unit.

## 6. Task-specific items

### 6.1 EX-stage integration log

  -----------------------------------------------------------------------
  Dependency              Version integrated      Integration status
  ----------------------- ----------------------- -----------------------
  Forwarding unit (T13)   Local temporary stub    Forwarding tests passed
                                                  against the stub.

  ALU (T07)               Local temporary stub    Supported operand/ADD
                                                  tests passed against
                                                  the stub.

  Branch unit (T08)       Local temporary stub    JAL/JALR redirect tests
                                                  and BEQ waveform
                                                  scenario passed against
                                                  the stub.

  M-unit (T09)            Local simplified stub   MUL/DIV stall, result,
                                                  stability and kill
                                                  tests passed against
                                                  the stub.
  -----------------------------------------------------------------------

Official neighbouring-group release identifiers were not available in
the working setup.

### 6.2 Synthesis study

The ZCU104 implementation uses the local stubs. The M-unit stub accounts
for 674 of the 878 LUTs and dominates this block's measured resource
usage. Regenerate the resource and timing results after replacing the
stubs with official T07, T08, T09, and T13 modules.

### 6.3 Evidence and deliverables

The Task 05 RTL deliverables are `immgen.v`, `ex_opsel.v`, and
`ex_stage.v`, together with their testbenches. The timing testbench is
additional evidence for the handbook's ADD → MUL → BEQ sequence.

## 7. Known issues

1.  **Temporary dependency stubs:** Replace local `forward_unit`, `alu`,
    `branch_unit`, and `muldiv` stubs with official T13/T07/T08/T09
    modules when available, then rerun verification and implementation.
2.  **M-unit timing:** The local M-unit stub is simplified and
    short-latency; its timing and resource use are not representative of
    the final M-unit.
3.  **B-type immediate interpretation:** The handbook's written IMM_B
    concatenation appears ambiguous for a 16-bit output. Current RTL and
    local testbench use four sign-copy bits; confirm against the
    coordinator's / G23 reference model.
4.  **Exception test coverage:** Incoming exception priority is tested.
    Add an independent branch-generated misaligned-target exception test
    checking cause and `tval`.
5.  **Shared definitions header:** Use the coordinator-provided
    `rv16_defs.vh` as the authoritative header and verify any working
    copy against it.
6.  **Critical path scope:** The measured worst setup path is inside the
    local M-unit stub; it is not a final full-core critical path.
7.  **Build automation:** Verification was run in Vivado XSim; a
    portable `make test` target has not been configured.

------------------------------------------------------------------------

## 7. ASIC Implementation --- SKY130A (OpenLane 2 / OpenROAD)

An out-of-context ASIC RTL-to-GDSII physical-design flow was executed
for the `ex_stage` top-level wrapper using **OpenLane 2 v2.3.10**,
targeting the **SkyWater SKY130A PDK** and **`sky130_fd_sc_hd`**
standard-cell library at **50 MHz (20 ns clock period)**.

> **Standalone G05 implementation notice:** This physical-design run
> targets `ex_stage` as a standalone top-level module and uses the local
> dependency stubs in `tb/stubs/ex_stage_dependency_stubs.v` for
> `forward_unit`, `alu`, `branch_unit`, and `muldiv`. It is not a layout
> of the fully integrated RV16 processor.

### 7.1 Physical-design flow

1.  **Synthesis (Yosys):** Mapped `ex_stage`, `ex_opsel`, `immgen`, and
    the local dependency stubs to **3,586 `sky130_fd_sc_hd` standard
    cells**.
2.  **Floorplan and PDN (OpenROAD):** Relative auto-sizing with
    `FP_CORE_UTIL = 40%`, I/O pin placement, tap/endcap cells, and
    VPWR/VGND power rings and stripes. The report records zero
    power-grid violations.
3.  **Placement and CTS (OpenROAD):** Timing- and routability-driven
    global placement with `PL_TARGET_DENSITY_PCT = 45%`; final
    standard-cell utilization was **39.75%**.
4.  **Routing and RC extraction (OpenROAD):** Global routing and
    five-iteration detailed routing; **20,536 vias**, zero reported
    routing DRC errors, antenna-diode repair, and parasitic extraction.
5.  **Sign-off checks:** Magic DRC, KLayout DRC, Netgen LVS,
    multi-corner STA, and antenna checks.

### 7.2 ASIC configuration

  Parameter                         Value
  --------------------------------- --------------------
  Top module                        `ex_stage`
  PDK                               `sky130A`
  Standard-cell library             `sky130_fd_sc_hd`
  OpenLane                          v2.3.10
  Clock frequency                   50 MHz
  Clock period                      20.0 ns
  Input delay                       4.0 ns
  Output delay                      4.0 ns
  Configured core utilization       40%
  Placement target density          45%
  Final standard-cell utilization   39.75%
  Typical STA corner                `nom_tt_025C_1v80`

### 7.3 ASIC sign-off metrics

  Metric                                       Reported result
  ---------------------------------- -------------------------
  Standard-cell count                                    3,586
  Die area                                        63,980.3 µm²
  Core area                                       55,308.0 µm²
  Final standard-cell utilization                       39.75%
  Total vias                                            20,536
  Magic DRC                                       0 violations
  KLayout DRC                                     0 violations
  Netgen LVS                           Clean; 0 unmatched pins
  Antenna violations                          0 net violations
  Register-to-register setup paths                0 violations
  All-path setup WNS (typical)                      −13.130 ns
  All-path setup TNS (typical)                     −208.470 ns
  Hold slack (typical)                               +0.451 ns
  Hold TNS (typical)                                  0.000 ns
  Total power (typical)                               1.844 mW
  Leakage power                                        24.6 nW

**Timing interpretation:** Register-to-register setup paths meet the 20
ns clock constraint. The reported all-path setup WNS of −13.130 ns and
TNS of −208.470 ns arise on input-to-register combinational paths
through the local `muldiv` stub's single-cycle 16-bit division and
remainder operators. The report therefore does **not** claim full
all-path setup closure. Hold timing is clean at the reported typical
corner.

### 7.4 Physical-design views

The merged project report includes rendered views of the final GDSII,
floorplan/power distribution network, standard-cell placement, and
detailed metal routing. The routed-layout screenshot is also available
as the OpenROAD GUI capture supplied for the report.

If the corresponding image files are included in the project archive,
keep them under `doc/` and embed them here:

  -----------------------------------------------------------------------
  View                                Suggested image path
  ----------------------------------- -----------------------------------
  Final GDSII layout                  `doc/ex_stage_gds.png`

  Floorplan and power distribution    `doc/ex_stage_floorplan_pdn.png`
  network                             

  Standard-cell placement             `doc/ex_stage_placement.png`

  Detailed metal routing              `doc/ex_stage_routing.png`

  OpenROAD GUI routed-layout capture  `doc/ex_stage_openroad_gui.png`
  -----------------------------------------------------------------------

Example Markdown embedding (uncomment after the image files have been
copied into `doc/`):

``` markdown
![Final GDSII layout](doc/ex_stage_gds.png)
![Floorplan and PDN](doc/ex_stage_floorplan_pdn.png)
![Standard-cell placement](doc/ex_stage_placement.png)
![Detailed metal routing](doc/ex_stage_routing.png)
![OpenROAD routed-layout view](doc/ex_stage_openroad_gui.png)
```

### 7.5 Environment and reproducibility

  --------------------------------------------------------------------------------
  Component                           Version / configuration
  ----------------------------------- --------------------------------------------
  Host OS                             Windows 11 with Ubuntu on WSL2

  OpenLane                            v2.3.10, Docker image
                                      `ghcr.io/efabless/openlane2:2.3.10`

  SKY130 PDK                          Volare `sky130A`, revision
                                      `0fe599b2afb6708d281543108caf8310912f54af`

  Configuration                       `layout/config.json`

  Timing constraints                  `layout/constraint.sdc`

  Final GDS                           `layout/results/ex_stage.gds`

  Metrics                             `layout/results/metrics.json`
  --------------------------------------------------------------------------------

Example command to reproduce the ASIC flow from the project directory:

``` bash
docker run --rm \
  -v "$PWD":/project \
  -v "$HOME/.volare":/root/.volare \
  -w /project/layout \
  ghcr.io/efabless/openlane2:2.3.10 \
  openlane --pdk-root /root/.volare config.json
```

Use the actual project directory and retain the original OpenLane run
directory when reproducing or inspecting results.

## 8. Updated limitations and sign-off notes

1.  **Temporary dependency stubs:** Replace local `forward_unit`, `alu`,
    `branch_unit`, and `muldiv` stubs with the official
    neighbouring-group modules when available, then rerun simulation and
    ASIC implementation.
2.  **M-unit timing:** The local M-unit stub uses simplified,
    short-latency behaviour. Its area, timing, and division/remainder
    path are not representative of the final M-unit.
3.  **ASIC setup timing:** Register-to-register setup paths are reported
    clean, but all-path setup WNS/TNS are negative because of the stub's
    input-to-register division/remainder path. Do not describe the
    complete design as having achieved all-path setup closure.
4.  **B-type immediate interpretation:** The handbook's written `IMM_B`
    concatenation appears ambiguous for a 16-bit output. The current RTL
    and local testbench use four sign-copy bits; confirm against the
    coordinator's / G23 reference model.
5.  **Exception coverage:** Incoming exception priority is tested. An
    independent branch-generated misaligned-target exception test
    checking cause and `tval` remains open.
6.  **Integration scope:** Both FPGA and ASIC results are out-of-context
    results for the standalone G05 EX-stage wrapper using local
    dependency stubs, not full-core implementation results.

------------------------------------------------------------------------

## 9. References

1.  RV16 Processor Project Handbook, EE2102H Digital VLSI Circuits, Task
    05 --- Immediate Generator and EX-stage Assembly, pp. 28--30;
    Appendix A (shared definitions); Appendix C (README and synthesis
    template).
2.  G05 RTL and testbench files: `immgen.v`, `ex_opsel.v`, `ex_stage.v`,
    `tb_immgen.v`, `tb_ex_opsel.v`, `tb_ex_stage.v`, timing testbench,
    and local dependency stubs.
3.  Vivado 2026.2 simulation, ZCU104 implementation, utilization,
    hierarchy, and timing reports.
4.  OpenLane 2 / OpenROAD SKY130A implementation report and sign-off
    summaries included in the merged G05 project report.
