# Reset Manager FPV plan

This plan defines the proposed formal verification environment for the Earl Grey reset manager.
It organizes the checks around the reset chain, from the power-on inputs and power manager requests to the leaf reset outputs.
The [requirements](requirements.md) establish the expected behavior at the block's ports and selected internal signals, and the [testplan](../../../data/rstmgr_env_fpv_testplan.hjson) assigns each requirement to planned checks and assertions.
The sections below define the [scope](#scope), [testbench architecture](#testbench-architecture) and proof strategy.

## The reset manager in Earl Grey
The reset manager generates power-on, life cycle and system root resets from the power-on inputs and the power manager's requests.
Each leaf reset derives from one of these roots and synchronizes its release to the clock of the receiving blocks.
Earl Grey's reset list assigns each leaf its root, clock and power domains; selected leaves also support software control through `SW_RST_CTRL_N`.
The [design specification](../../../ip_autogen/rstmgr/README.md) describes the reset generation logic.

The block's interfaces support the following functions:

* The **analog sensor top** supplies one power-on input per power domain.
  The reset manager filters and stretches the always-on input before releasing any reset.
* The **power manager** requests the life cycle and system resets per power domain.
  The reset manager reports the assertion of each root reset to the power manager.
* **Every block of the chip** receives its leaf resets from the reset manager.
* The **alert handler** receives a reset-active indication for each leaf, which prevents false ping failures from blocks held in reset.
  The specification also requires a consistency check for each leaf reset ([Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)), and the reset manager sends a fatal alert when a leaf reset asserts without a cause.
  The checks on the four leaf resets of `lc_io_div4` wait on a specification question: whether a fault on one of them must raise the consistency error.
* **Software** can read the recorded reset cause and the stored crash dumps from the alert handler and Ibex core wrapper.

![The reset manager and its neighbors, drawn for Earl Grey: the signals it exchanges with each, and the FPV boundary at its ports](rstmgr_fpv_system.svg)

The verification boundary is at the reset manager ports; the testbench models its neighbors without instantiating their RTL.
The requirements follow the interface document's naming convention and omit port suffixes `_i` and `_o`: `resets` for `resets_o`, `pwr` for `pwr_i` and `pwr_o`, `por_n` for `por_n_i`, and `tl` for `tl_i` and `tl_o`.
Inputs marked free in the table may change at any time, subject to the stated constraints and assumptions.

| Neighbor | Inputs of the reset manager | Outputs of the reset manager | In the environment |
|---|---|---|---|
| Analog sensor top | `por_n_i` | - | The power-on inputs are free, glitches included. |
| Power manager | `pwr_i` | `pwr_o`, `sw_rst_req_o` | The requests are free, except for the rules in [Assumptions](#assumptions). The environment checks the reported root reset states. |
| Every block of the chip | - | `resets_o` | The environment checks every leaf reset. |
| Alert handler | `alert_rx_i`, `alert_dump_i` | `alert_tx_o`, `rst_en_o` | The environment assumes that the alert handler follows the alert protocol ([Assumptions](#assumptions)). It checks the fatal alerts and the reset-active indications. The crash dump input is free. |
| Ibex core wrapper | `cpu_dump_i` | - | The crash dump input is free. |
| Debug module | - | - | The debug module has no port on the reset manager. Its non-debug-module reset request reaches the reset manager through the power manager. |
| TL-UL host | `tl_i` | `tl_o` | The environment assumes that the host follows the TL-UL handshake. Requests remain free except for the held-request tasks in [Constraints](#constraints). |
| DFT | `scanmode_i`, `scan_rst_ni` | - | The scan reset is free. Scan mode is on only in the Scan mode proof ([Constraints](#constraints)). |
| Clock manager and analog sensor top | `clk_i`, `clk_aon_i`, `clk_main_i`, `clk_io_i`, `clk_io_div4_i`, `clk_usb_i`, `clk_por_i` | - | Each clock is free: it can run at any ratio to the others, and every clock except the always-on clock can stop ([Abstractions](#abstractions), [Assumptions](#assumptions)). |
| The reset manager itself | `rst_ni`, `rst_por_ni` | - | The top connects these two resets to two leaf resets of the reset manager. In the proofs of the whole reset manager, the environment leaves both inputs free and does not connect them to those leaf resets. |

## How the plan fits together
Each testpoint verifies related requirements through named checks.
For example, the software reset control testpoint checks both register writes and the reset values shown below.

| Step | Example |
|---|---|
| Specification | [`SW_RST_CTRL_N.VAL`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [Register Reinitialization](../../../../../util/reggen/README.md#register-reinitialization) |
| Requirement | [REQ_SW_09](requirements.md#req_sw_09): After the reset manager's own reset, every bit of `SW_RST_CTRL_N` shall be 1. |
| Testpoint | [`sw_rst_ctrl`](../../../data/rstmgr_env_fpv_testplan.hjson#sw_rst_ctrl) checks the software reset bits' reset values, unlocked writes and permitted causes of change. Its requirements are [REQ_SW_06](requirements.md#req_sw_06), [REQ_SW_08](requirements.md#req_sw_08), [REQ_SW_09](requirements.md#req_sw_09), [REQ_SW_11a](requirements.md#req_sw_11a). |
| Checker | The reset wiring checker implements the assertions for `sw_rst_ctrl`. |
| Check | *software bit equals 1 after reset*, one of the 3 checks of `sw_rst_ctrl` (*unlocked software bit takes written value*, *software bit equals 1 after reset*, *software bit changes only on write*) |
| Planned assertion | `assert_SwRstCtrl_SoftwareBitEquals1AfterReset` |
| Why the check proves the requirement | Each bit is compared with 1 in the first step after reset. A bit that resets to 0 would hold its leaf in reset and fail the check. |

The [feature checkers](#feature-checkers) implement these assertions in modules grouped by function.
The [proof tasks](#proofs) select the checker assertions, design boundary and environment needed for each run.

### Sources
Each requirement cites the document section, register or configuration entry that defines its behavior.
A *Specification gap* annotation identifies behavior that the cited documents do not settle.
An *Unspecified timing* annotation marks a requirement whose behavior is specified but whose timing remains unresolved.

| Source | Documents | What the plan takes from them |
|---|---|---|
| The reset manager specification | [theory of operation](../../../ip_autogen/rstmgr/doc/theory_of_operation.md), [interfaces](../../../ip_autogen/rstmgr/doc/interfaces.md), [registers](../../../ip_autogen/rstmgr/doc/registers.md), [register description](../../../ip_autogen/rstmgr/data/rstmgr.hjson) | Functional behavior and register access policies |
| The reset manager testplans | [testplan](../../../ip_autogen/rstmgr/data/rstmgr_testplan.hjson), [countermeasure testplan](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson) | Behavior specified only in a testpoint |
| The top | [top description](../../../data/top_earlgrey.hjson), [reset manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson), [design doc](../../design/README.md) | The reset list: the root, the clock, the power domains and the software bit of each leaf reset |
| The neighbors | [power manager theory of operation](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md), [alert handler theory of operation](../../../ip_autogen/alert_handler/doc/theory_of_operation.md) | Power manager requests and alert handler protocol |
| OpenTitan's shared documents and package | [comportability specification](../../../../../doc/contributing/hw/comportability/README.md), [register tool](../../../../../util/reggen/README.md), [TL-UL specification](../../../../ip/tlul/README.md), [multi-bit values](../../../../ip/prim/rtl/prim_mubi_pkg.sv) | Reset and alert conventions, register access types and multi-bit encodings |

### Check kinds
| Kind | What it says |
|---|---|
| `forward` | The specified cause produces the required response within its deadline, if one is defined. |
| `backward` | A response occurs only when a permitted cause has occurred. |
| `both` | The output equals its expected value at every step, which covers both directions. |
| `legal` | The output remains within its allowed set of values. |
| `stable` | The value remains unchanged unless a permitted update occurs. |
| `structure` | A query checks the elaborated design's connections or output lists, without an assertion. |
| `waits on a specification question` | The specification does not yet say what the assertion must require. |

Checks that wait on a specification question are named in the testplan but cannot be implemented until the expected behavior is resolved.
Their testpoint descriptions state the missing specification detail.
Where a testpoint has no direct check, it identifies the checks or design review used to verify each requirement.
Forward checks without a specified deadline require an eventual response under the clock fairness conditions in [Assumptions](#assumptions).

## Scope
### Features

| Feature | Checked by |
|---|---|
| The power-on reset: the filter, the stretch and the release | The power-on reset checker |
| The life cycle and system resets | The root reset checker |
| The leaf resets: assertion with the root, release on the leaf clock, software controlled resets, the reset-active indications | The leaf reset checker |
| The reset consistency checks, their error bits and the fatal alerts | The consistency error checker |
| The root, the clock, the power domains and the software bit of every leaf reset, the shadow resets, and the reports of the root resets to the power manager | The reset wiring checker |
| The scan reset and the scan mode input | The reset wiring checker |
| The locks of the software reset registers | The reset wiring checker and [TL-UL ABVIP](#tl-ul-abvip) |
| The TL-UL protocol on the register bus | The TL-UL ABVIP |

[Testbench architecture](#testbench-architecture) describes each of these parts.

### Security countermeasures
The following countermeasures are defined in the register description and covered by OpenTitan's [`rstmgr_sec_cm_testplan.hjson`](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson).
Their FPV testpoints target stage V2S ([Sign-off criteria per stage](#sign-off-criteria-per-stage)).

| Countermeasure | What it is | Testpoints |
|---|---|---|
| `LEAF.RST.BKGN_CHK` | A check on each leaf reset. It raises an error when the leaf reset asserts while neither its root nor its software request is asserted. | `cnsty_fault`, `cnsty_no_false`, `error_alert` |
| `LEAF.FSM.SPARSE` | Each consistency check uses a sparsely encoded state machine and raises an error for an invalid state. | `cnsty_fsm`, `error_alert` |
| `LEAF.RST.SHADOW` | A block with shadowed registers receives a second leaf reset for its shadow copies, so that one fault on a reset line does not reset both copies. | `leaf_shadow` |
| `SW_RST.CONFIG.REGWEN` | Each software reset bit has a lock bit. Once software clears the lock bit, the reset bit keeps its value. | `sw_rst_lock` |
| `SCAN.INTERSIG.MUBI` | The scan mode input carries a multi-bit code. The reset manager takes every value other than True as scan mode off. | `scan_mubi` |

The plan has no testpoint for `BUS.INTEGRITY` and `DUMP_CTRL.CONFIG.REGWEN` ([Out of scope](#out-of-scope)).

### Out of scope

* **The reset cause record and the crash dumps.**
  The reset manager records the cause of each reset in `RESET_INFO`, and it stores the crash dumps of the alert handler and of the processor.
  Verification of these records is outside the reset-tree and countermeasure scope of this plan, which has no check on `RESET_INFO`, `RESET_REQ`, `ALERT_INFO` and `CPU_INFO`, or on their control registers.
* **The other registers, bus integrity and the alert test.**
  The checks observe the two software reset registers and `ERR_CODE`; bus requests remain free subject to the protocol assumptions.
  The access policies of other registers, responses to requests with incorrect integrity codes, and alerts triggered by `ALERT_TEST` writes are outside scope.
  The backward alert checks still accept an alert-test write as a permitted cause.
* **Metastability in the synchronizers.**
  In a proof, a synchronizer flop always samples a clean 0 or 1.
  The proofs therefore do not show what the consistency checks do when a synchronizer takes one more or one fewer clock edge than in the proof.
* **The planned split into an always-on part and a power-gated part.**
  The reset manager's specification plans this split, and the RTL does not have it yet.
  The plan has no requirement for it.
* **The answers to the alert handler's pings.**
  The shared alert sender answers the pings.
  The plan checks that the reset manager sends each fatal alert, and it does not check the ping answers.

## Testbench architecture
The proposed environment instantiates `rstmgr` with Earl Grey's reset tree and binds `rstmgr_fpv_env` into the block without modifying the RTL.
This environment module contains the feature checkers and TL-UL ABVIP, including the plan's assertions, assumptions and covers.
It observes all reset manager ports and the following internal signals:

* the life cycle and system root resets, which the checks compare with the requests on the `pwr_i` port (the power-on root is read at the `por_aon` bits of `resets_o`);
* the parent reset of each leaf reset, which is the input that its root drives, and the clock and the software request of each leaf reset;
* the error outputs of each consistency check;
* the values of `SW_RST_CTRL_N`, `SW_RST_REGWEN` and `ERR_CODE`.

![The FPV environment, drawn for Earl Grey: the reset manager RTL and the top-level checker bound to it, the part of the design that each checker watches, and the reset list that gives the reset wiring checker its expected values](rstmgr_fpv_tb.svg)

### TL-UL ABVIP
The environment connects `tlul_abvip`, the shared TL-UL assertion-based verification IP, to the register bus.
It provides protocol checks and a transaction monitor:

* **Protocol rules.**
  The ABVIP assumes that the host follows the TL-UL handshake on `tl_i`.
  The opcode, the size, the address and the data are free ([Assumptions](#assumptions)).
  It asserts that the reset manager follows the TL-UL rules on `tl_o`.
  These device rules run in the Top wiring proof ([Proofs](#proofs)).
* **Bus monitor.**
  The monitor tracks each accepted request through its response and reports writes to the register checkers with their address, data and byte mask.
  It determines whether a request qualifies as a software write from the opcode, size, mask and integrity codes, independently of the reset manager's response.

The software reset and lock checks use these writes to maintain independent reference values for `SW_RST_CTRL_N` and `SW_RST_REGWEN`.

### Feature checkers
| Checker | What it checks | Testpoints it proves | Its assertions are repeated per |
|---|---|---|---|
| Power-on reset checker | Asynchronous assertion from the power-on input and release after the stretch interval | `por_assert`, `por_release`, `por_main` | - |
| Root reset checker | Life cycle and system root responses to power manager requests and the power-on root | `root_assert`, `root_release` | Tree and power domain |
| Leaf reset checker | Leaf responses to parent and software resets, and the corresponding reset-active indication | `leaf_assert`, `leaf_release`, `leaf_sw_rst`, `rst_en` | Leaf reset |
| Consistency error checker | Detection of unexplained leaf assertions and invalid checker states; absence of false errors; error bits and fatal alerts | `cnsty_fault`, `cnsty_no_false`, `cnsty_fsm`, `error_alert` | Leaf reset |
| Reset wiring checker | Leaf root, clock, domain and software-bit connections against the top's reset list; shadow resets, software reset locks, root reports and scan reset | `module_cascade`, `root_report`, `sw_rst_ctrl`, `sw_rst_lock`, `leaf_shadow`, `scan_reset`, `scan_mubi`, and the wiring checks of `leaf_assert`, `leaf_release`, `leaf_sw_rst` and `rst_en` | Leaf reset |

Per-leaf assertions are proved separately so that failures identify the affected leaf.
The reset wiring checker operates on the whole block, where it can compare all leaf connections and observe the registers and scan inputs.
Each assertion uses its planned testplan name and cites its requirements and testpoint in a comment.

The testplan explains how `power_domains` and `reset_requests` are verified by composition of other checks; neither adds assertions.
The requirements in `sw_rst_blocks` concern the suitability of blocks for software reset and are verified by review of the top-level design.

### Fault injection
Fault-injection tasks verify responses to events that legal inputs cannot produce, such as an unexplained leaf reset assertion or an invalid consistency-check state.
The task frees the relevant internal signal so the formal tool can drive arbitrary values ([Abstractions](#abstractions)).

| Freed signal | What the check requires | Testpoints |
|---|---|---|
| The output of one leaf reset | The leaf's consistency check reports the injected reset fault. | `cnsty_fault` |
| The error outputs of the consistency checks | The corresponding error bit is set and remains set, and the fatal alert is sent while the bit is 1. | `cnsty_fault`, `cnsty_no_false`, `cnsty_fsm`, `error_alert` |
| The output of one shadow leaf reset | The leaf reset that it shadows does not assert. A fault on the shadowed leaf reset does not assert its shadow leaf reset either. | `leaf_shadow` |
| The state of one consistency check | An invalid state raises the FSM error and sets `ERR_CODE.FSM_ERR`. | `cnsty_fsm` |

### Reference value sources
Expected values come from the top configuration and specification sources below, rather than from the logic being checked.
This keeps a wrong RTL connection or value from being reproduced in the reference model.

| Reference value | Where the environment takes it from |
|---|---|
| The root, the clock and the software bit of each leaf reset | The reset list of the top description, `top_earlgrey.hjson` |
| The power domains of each leaf reset, and which leaf resets are shadowed | The reset manager configuration of the top, `top_earlgrey_rstmgr.ipconfig.hjson` |
| Register offsets and field positions | The register description, `rstmgr.hjson` |
| The stretch count, the delay of the synchronizers and the number of software leaf resets | The parameters that the requirements name: [Terms](requirements.md#terms) gives each value and the line of the specification that states it |
| The True and False values of a multi-bit signal | The shared package `prim_mubi_pkg`, which both ends of each signal use |

Requirements marked *Specification gap* retain a proposed interpretation for review; they do not establish an expected value from the RTL.
The environment also uses the RTL port type definitions to connect its signals.

## Verification strategy
The proof tasks separate reset generation, leaf behavior and whole-block connections.
The abstractions below retain all design behavior while freeing selected signals; constraints and assumptions restrict the explored inputs and identify the resulting coverage limits.
Each assumption cites its basis or records that the specification does not define the rule.

### Proofs
A reset travels down a chain of three links: the power-on root, the life cycle or system root, and the leaf reset, which is an output of the reset manager.
The Power-on root and Root control proofs use the whole reset manager, with checks on the corresponding roots.
The Root control proof frees the two power-on resets to separate its checks from the power-on reset logic.
The Leaf proof uses one leaf reset with its parent reset free.
A free parent reset includes every sequence that the real parent can produce, so a result under that abstraction also holds for the connected design.

![The proposed proofs along the reset chain, with free parent resets between proof units and a contract from the Top wiring proof to the software reset checks of the Leaf proof](rstmgr_fpv_proofs.svg)

| Proof | Checker | Testpoints | Design part and setup |
|---|---|---|---|
| Power-on root | Power-on reset checker | `por_assert`, `por_release`, `por_main` | The whole reset manager, with the checks at its ports; the power-on input is free, and the always-on clock never stops |
| Root control | Root reset checker | `root_assert`, `root_release` | The whole reset manager, with the checks at its ports; the requests on `pwr_i` and every clock are free, and the tool frees the two power-on resets |
| Leaf | Leaf reset checker | `leaf_assert`, `leaf_release`, `leaf_sw_rst`, `rst_en` | One leaf reset with its consistency check, once per leaf output; the parent reset, the leaf clock, the clock `clk_i` and the reset `rst_ni` of the reset manager, and the software request are free, except that the `leaf_sw_rst` checks assume the software request contract below |
| Consistency | Consistency error checker | `cnsty_fault`, `cnsty_no_false`, `cnsty_fsm` | One leaf reset with its consistency check, once per checked leaf output; each task uses the cut points named by its check, or no cut point for the held- and free-request checks of `cnsty_no_false` ([Fault injection](#fault-injection)) |
| Top wiring | Reset wiring checker, consistency error checker | `module_cascade`, `root_report`, `sw_rst_ctrl`, `sw_rst_lock`, `leaf_shadow`, `error_alert`, and the wiring checks of `leaf_assert`, `leaf_release`, `leaf_sw_rst`, `rst_en`, `cnsty_fault` and `cnsty_no_false` | The whole reset manager; every input is free, `rst_ni` and `rst_por_ni` included, except `scanmode_i`, which is never True, and the registers start from reset. The tool frees the output of one leaf reset, or the error outputs of the consistency checks, in the tasks of the consistency testpoints ([Fault injection](#fault-injection)). The TL-UL ABVIP asserts its device rules. |
| Scan mode | Reset wiring checker | `scan_reset`, `scan_mubi` | The whole reset manager; every input is free, `rst_ni` and `rst_por_ni` included, and `scanmode_i` takes every value |
| The design's own assertions | None: the assertions written in the RTL | - | The whole reset manager. The results of this proof are reported separately from the checker proofs. |

Only the `leaf_sw_rst` checks of the Leaf proof assume that a software request changes at a rising edge of `clk_i` or while the reset manager's own reset is asserted.
The other Leaf checks leave the request free.
This rule is a contract: the Top wiring proof checks it at each leaf's software request input, and the `leaf_sw_rst` checks assume it (assume-guarantee reasoning).

A consistency forward check makes no claim over a response window in which `rst_ni` is asserted at any sampled edge, because that reset clears the error bits.

### Abstractions
The abstractions are applied in the formal setup without editing the RTL.
The [proof tasks](#proofs) identify the signals freed in each run.

| Abstraction | Why the result holds for the design | What another check covers |
|---|---|---|
| Each design clock is a free input sampled on one fast reference clock. | The model permits every clock ratio and permits clocks to stop, except where a running clock is assumed. Design flops still sample on rising edges of their own clocks. | All proof tasks use this clock model. |
| The parent reset is free in the Root control and Leaf proofs. | The free input includes every sequence that the real parent reset can produce. | The preceding proof establishes parent reset behavior; Top wiring checks each leaf's parent connection. |
| Fault-injection tasks free a leaf or shadow output, consistency-check state, or consistency-check error outputs. | The free signal includes all values produced by the connected design. | The Leaf proof checks the leaf reset without a freed signal. |

### Constraints

* **Scan mode is on only in the Scan mode proof** (`scanmode_i`).
  In every other proof `scanmode_i` takes any value other than True, so scan mode stays off.
  While scan mode is on, the scan reset replaces the root resets.
  The proofs do not show the reset trees, the software controlled resets or the consistency checks while scan mode is on.
  In the Scan mode proof, only the check that the scan reset asserts every leaf applies during scan mode.
  The other leaf checks apply only before scan mode is first enabled; they make no claim after a scan episode while the post-scan behavior remains unspecified.
* **The synchronizers are ideal.**
  A synchronizer flop samples a clean 0 or 1 at every clock edge.
  The proofs do not show the effect of metastability ([Out of scope](#out-of-scope)).
* **No signal integrity error on the alert lines.**
  The environment keeps each signal pair of the alert handler complementary ([Assumptions](#assumptions)).
  The alert sender's response to a non-complementary pair is outside scope.
* **Held-request runs keep each software request asserted until the reset manager's own reset** (`SW_RST_CTRL_N`).
  This restriction applies to the held-request checks in `cnsty_no_false` and the corresponding fault-injection tasks in `cnsty_fault`.
  After each release of the reset manager's own reset, the software writes leave a bit at 1, or clear it once and leave it cleared until the next own reset.
  In a leaf proof without registers, the software request stays released or asserts once and stays asserted; it is free while the own reset is asserted.
  Because the restriction applies to software writes rather than the register value, the proof still permits the reset manager's own reset during a software reset.
  The specification does not define how long software must hold a software reset bit at a value.
  The unrestricted-write checks await clarification; for software-controlled leaves, the held-request result also depends on that answer.
  These tasks do not verify the response to repeated software reset changes between own resets.

### Assumptions
The environment applies the following assumptions to the reset manager's neighbors.
Inputs remain free except for these rules and the task-specific constraints above.

* **The power manager holds each request until its root is reported asserted** (`pwr_i`, `pwr_o`).
  Neither this handshake nor the contents of `pwr_o` are specified; the report checks in `root_report` await clarification.
  The `root_assert` forward checks allow either root assertion or withdrawal of the request, so they do not assume the handshake.
  The hold rule is instead needed when composing those checks to verify a requirement that the requested reset occurs.
* **The always-on clock never stops** (`clk_aon_i`).
  The analog sensor top supplies this clock continuously ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)).
  The POR release proof needs its rising edges to advance the power-on stretch count.
* **The alert handler follows the alert protocol** (`alert_rx_i`).
  Its signal pairs remain complementary and follow the four-phase handshake defined by [Differential Alert Signaling](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#differential-alert-signaling).
  This assumption isolates sender behavior from protocol errors introduced by the receiver.
* **The bus host holds each request until the reset manager accepts it** (`tl_i`).
  The host follows the TL-UL handshake so that device checks are not affected by host protocol violations.
  Requests otherwise remain free, including the timing and order of software reset writes, except in the held-request tasks described under [Constraints](#constraints).

Every other clock is free and can stop.
Each reset liveness check requires the clocks needed for its response to keep running.
Power-on release needs the AON clock, life cycle and system root release needs the io_div4 clock inputs, and leaf release needs its leaf clock.
No specification says that a clock restarts after it stops.
Checks of asynchronous assertion from a power-on input or a leaf's parent reset need no clock edge.
Software reset assertion depends on the leaf clock and the synchronization delay.
The unbounded checks that a fatal alert repeats require `clk_i` to keep running and the alert handler to complete each handshake.

The `reset_requests` testpoint composes checks that leave the power manager requests free.
Its interpretation of each reset category additionally relies on the power manager raising the requests specified in the reset [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); this premise is not applied as an assumption in those proofs.
The reset manager has no life cycle or debug input with which to determine the category independently.
The power manager handles one reset category at a time ([Reset Recording](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md#reset-recording)).

The checker proofs do not use the assumptions that are written in the design.

### Vacuity and covers
Each proof task runs its covers before its assertions to check that assertion triggers and required operating scenarios remain reachable:

* **Precondition covers**, one per assertion, establish reachability of its trigger.
* **Witness covers**, one per assumption, constraint and assumed contract, check that the affected legal scenarios remain reachable.

The free clocks also have covers: each clock toggles, each clock except the always-on clock stops, and a leaf reset asserts while its own clock is stopped.
A requirement does not close while one of its covers is unreached ([Sign-off criteria per stage](#sign-off-criteria-per-stage)).

### Sign-off criteria per stage
The plan follows OpenTitan's [verification stages for FPV](../../../../../doc/project_governance/development_stages.md).
A requirement closes when its checks are proven, their covers are reached, and every contract that its proof assumes is proven ([Proofs](#proofs)).
Each constraint of its proof must be lifted, or recorded with what it leaves unchecked ([Constraints](#constraints)).
Each requirement targets its testpoint's stage, but remains open if a required check is scheduled later, such as the `leaf_shadow` wiring check.
Requirements that depend on an unanswered specification question also remain open until the behavior is resolved and the corresponding checks are proved.

| Stage | OpenTitan's main criteria | In this plan |
|---|---|---|
| V1 | The testplan is reviewed, the assertions are bound, and the main functional path is proven. | `por_assert`, `por_release`, `root_assert`, `root_release`, `leaf_assert` and `leaf_release`: the path from the power-on input and the power manager's requests to the leaf resets, which is the reset manager's main functional path. |
| V2 | Every assertion is written, the assumptions are reviewed, 90 % of the assertions are proven, and coverage is at least 90 % for code and 75 % for cone of influence. | Every other functional testpoint, and the device rules of the TL-UL ABVIP. |
| V2S | The checks of the security countermeasures pass. | Consistency checks, shadow resets, software reset locks and scan mode. Consistency fault-detection checks remain blocked until their detection time is specified. |
| V3 | Every assertion is proven, and code and cone-of-influence coverage are 100 %. | Every testpoint. |

## Building and running tests
The proposed [dvsim](https://github.com/lowRISC/dvsim) entry is `rstmgr_env_fpv`.
Implementation will add it to Earl Grey's formal configuration, `hw/top_earlgrey/formal/top_earlgrey_fpv_ip_cfgs.hjson`, together with the environment code and the tasks in [Proofs](#proofs).
The environment and its dvsim entry remain to be implemented.
Each planned assertion name includes its testpoint so that results can be mapped back to the testplan.

## Requirements
The 74 requirements are provided as a [requirements page](requirements.md) and in [`rstmgr_env_fpv_requirements.hjson`](../../../data/rstmgr_env_fpv_requirements.hjson).
Of these, 70 have specification support, including 3 with unspecified timing.
The remaining 4 are marked *Specification gap*: the cited documents are silent, and the proposed interpretations remain to be resolved.

The following requirements have no deciding check until their specification questions are resolved:

* Root reset reports ([REQ_LC_04](requirements.md#req_lc_04), [REQ_SYS_04](requirements.md#req_sys_04)): the contents of the reports to the power manager are not specified.
* Software leaf response to the system root ([REQ_TOP_02](requirements.md#req_top_02)): this requirement calls for assertion when the system root alone asserts, but [`REQ_LEAF_04`](requirements.md#req_leaf_04) forbids it because every software leaf is assigned to the life cycle root.

Every check associated with these requirements is blocked by a specification question.
The `sw_rst_blocks` requirements use top-level design review rather than formal checks and are therefore listed separately in the testplan.

## Testplan
The [testplan](../../../data/rstmgr_env_fpv_testplan.hjson) lists the checks and the planned assertions of every testpoint.
