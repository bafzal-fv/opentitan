# Reset Manager FPV plan

This plan proposes block-level formal verification of the Earl Grey reset manager.
The proposed testbench uses this top's reset tree, with checkers and proof tasks organized around the reset chain.
The [requirements](requirements.md) specify the expected behavior of the reset manager, at its ports and on the internal signals that [Testbench architecture](#testbench-architecture) lists.
The [testplan](../../../data/rstmgr_env_fpv_testplan.hjson) maps those requirements to checkers and planned assertions.
[Scope](#scope) lists what the environment checks and what it leaves out.

## The reset manager in Earl Grey
The reset manager generates the chip's resets.
It builds a power-on reset from the power-on inputs, and a life cycle reset and a system reset from the requests of the power manager.
These three are the root resets.
A leaf reset is a copy of one root reset, synchronized to the clock of the blocks that receive it.
The top's reset list gives each leaf reset its root, its clock and its power domains.
Software can hold some leaf resets asserted through the register `SW_RST_CTRL_N`.
The [design specification](../../../ip_autogen/rstmgr/README.md) describes how the block works.

The reset manager has these jobs with its neighbors:

* From the **analog sensor top** it takes one power-on input per power domain.
  It filters and stretches the always-on input before it releases any reset.
* The **power manager** requests the life cycle and system resets per power domain.
  The reset manager reports back when each root reset is asserted.
* **Every block of the chip** receives its leaf resets from the reset manager.
* For the **alert handler** it marks each leaf reset that is active, so that a block in reset raises no false ping failure.
  A consistency check watches each leaf reset, as the specification says ([Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)), and the reset manager sends a fatal alert when a leaf reset asserts without a cause.
  The checks on the four leaf resets of `lc_io_div4` wait on a specification question: whether a fault on one of them must raise the consistency error.
* It records the reset cause and keeps the crash dumps of the alert handler and of the Ibex core wrapper for **software**.

![The reset manager and its neighbors, drawn for Earl Grey: the signals it exchanges with each, and the FPV boundary at its ports](rstmgr_fpv_system.svg)

The testbench models the neighboring blocks at the reset manager ports, and no neighbor is part of a proof.
For each neighbor, the table gives the reset manager ports and what the environment does with them.
The requirements name a port without its suffix `_i` or `_o`, as the interfaces doc does: `resets` for `resets_o`, `pwr` for `pwr_i` and `pwr_o`, `por_n` for `por_n_i`, and `tl` for `tl_i` and `tl_o`.
A free input can change at any time.

| Neighbor | Inputs of the reset manager | Outputs of the reset manager | In the environment |
|---|---|---|---|
| Analog sensor top | `por_n_i` | - | The power-on inputs are free, glitches included. |
| Power manager | `pwr_i` | `pwr_o`, `sw_rst_req_o` | The requests are free, except for the rules in [Assumptions](#assumptions). The environment checks the reports of the root resets. |
| Every block of the chip | - | `resets_o` | The environment checks every leaf reset. |
| Alert handler | `alert_rx_i`, `alert_dump_i` | `alert_tx_o`, `rst_en_o` | The environment assumes that the alert handler follows the alert protocol ([Assumptions](#assumptions)). It checks the fatal alerts and the reset-active indications. The crash dump input is free. |
| Ibex core wrapper | `cpu_dump_i` | - | The crash dump input is free. |
| Debug module | - | - | The debug module has no port on the reset manager. Its non-debug-module reset request reaches the reset manager through the power manager. |
| TL-UL host | `tl_i` | `tl_o` | The environment assumes the host's handshake. The host's requests are free, so software can write the software reset registers at any time. |
| DFT | `scanmode_i`, `scan_rst_ni` | - | The scan reset is free. Scan mode is on only in the Scan mode proof ([Constraints](#constraints)). |
| Clock manager and analog sensor top | `clk_i`, `clk_aon_i`, `clk_main_i`, `clk_io_i`, `clk_io_div4_i`, `clk_usb_i`, `clk_por_i` | - | Each clock is free: it can run at any ratio to the others, and every clock except the always-on clock can stop ([Abstractions](#abstractions), [Assumptions](#assumptions)). |
| The reset manager itself | `rst_ni`, `rst_por_ni` | - | The top connects these two resets to two leaf resets of the reset manager. In the proofs of the whole reset manager, the environment leaves both inputs free and does not connect them to those leaf resets. |

## How the plan fits together
Each testpoint groups the checks for one behavior.
The table follows one requirement from its specification to its planned assertions.

| Step | Example |
|---|---|
| Specification | [`SW_RST_CTRL_N.VAL`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [Register Reinitialization](../../../../../util/reggen/README.md#register-reinitialization) |
| Requirement | [REQ_SW_09](requirements.md#req_sw_09): After the reset manager's own reset, every bit of `SW_RST_CTRL_N` shall be 1. |
| Testpoint | [`sw_rst_ctrl`](../../../data/rstmgr_env_fpv_testplan.hjson#sw_rst_ctrl): a software reset bit is 1 after reset, takes each software write while its lock bit is 1, and changes on nothing else. It covers [REQ_SW_06](requirements.md#req_sw_06), [REQ_SW_08](requirements.md#req_sw_08), [REQ_SW_09](requirements.md#req_sw_09), [REQ_SW_11a](requirements.md#req_sw_11a). |
| Checker | The reset wiring checker, the module that holds the assertions of `sw_rst_ctrl` |
| Check | *software bit equals 1 after reset*, one of the 3 checks of `sw_rst_ctrl` (*unlocked software bit takes written value*, *software bit equals 1 after reset*, *software bit changes only on write*) |
| Planned assertion | `assert_SwRstCtrl_SoftwareBitEquals1AfterReset` |
| Why the check proves the requirement | The check compares each bit with 1 in the first step after the reset. A bit that resets to 0 holds its leaf in reset and fails it. |

A checker is a module that holds the assertions of one feature, or of a few related ones ([Feature checkers](#feature-checkers)).
A proof is one run of the formal tool on the assertions of one checker, or of a part of them ([Proofs](#proofs)).

### Sources
Each requirement names its source: a section, a register or a configuration key of the documents below.
Where no specification states a part of a rule, the requirement marks that part.

| Source | Documents | What the plan takes from them |
|---|---|---|
| The reset manager specification | [theory of operation](../../../ip_autogen/rstmgr/doc/theory_of_operation.md), [interfaces](../../../ip_autogen/rstmgr/doc/interfaces.md), [registers](../../../ip_autogen/rstmgr/doc/registers.md), [register description](../../../ip_autogen/rstmgr/data/rstmgr.hjson) | The rules of every feature and register |
| The reset manager testplans | [testplan](../../../ip_autogen/rstmgr/data/rstmgr_testplan.hjson), [countermeasure testplan](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson) | The rules that only a testpoint states |
| The top | [top description](../../../data/top_earlgrey.hjson), [reset manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson), [design doc](../../design/README.md) | The reset list: the root, the clock, the power domains and the software bit of each leaf reset |
| The neighbors | [power manager theory of operation](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md), [alert handler theory of operation](../../../ip_autogen/alert_handler/doc/theory_of_operation.md) | The requests of the power manager and the rules of the alert handler |
| OpenTitan's shared documents and package | [comportability specification](../../../../../doc/contributing/hw/comportability/README.md), [register tool](../../../../../util/reggen/README.md), [TL-UL specification](../../../../ip/tlul/README.md), [multi-bit values](../../../../ip/prim/rtl/prim_mubi_pkg.sv) | The reset and alert conventions, the register access types and the values of a multi-bit signal |

### Check kinds
The testplan gives each check a kind:

| Kind | What it says |
|---|---|
| `forward` | When the cause happens, the design responds within the time that the requirement gives. |
| `backward` | The design responds only when the cause happened. |
| `both` | The output equals its expected value at every step, which covers both directions. |
| `legal` | The output stays inside its allowed values. |
| `stable` | The output does not change without its cause. |
| `structure` | A query checks the elaborated design's connections or output lists, without an assertion. |
| `waits on a specification question` | The specification does not yet say what the assertion must require. |

A check of kind "waits on a specification question" names a planned assertion whose implementation waits for the answer.
The description of its testpoint names the question.
A testpoint that has no check of its own names, for each requirement, the checks of other testpoints or the review that decides it.
A forward check of a requirement with no deadline requires the response at some later step.
It is a liveness property, and it holds on every trace on which the clocks that the response needs keep running ([Assumptions](#assumptions)).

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
| The locks of the software reset registers | The reset wiring checker, with the TL-UL ABVIP (a set of TL-UL protocol assertions, [TL-UL ABVIP](#tl-ul-abvip)) |
| The TL-UL protocol on the register bus | The TL-UL ABVIP |

[Testbench architecture](#testbench-architecture) describes each of these parts.

### Security countermeasures
The reset manager register description lists the security countermeasures of the reset manager.
OpenTitan's testplan for them is [`rstmgr_sec_cm_testplan.hjson`](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson).
The table shows what each countermeasure is and which testpoints of this plan check the behavior behind it.
These testpoints are due at stage V2S ([Sign-off criteria per stage](#sign-off-criteria-per-stage)).

| Countermeasure | What it is | Testpoints |
|---|---|---|
| `LEAF.RST.BKGN_CHK` | A check on each leaf reset. It raises an error when the leaf reset asserts while neither its root nor its software request is asserted. | `cnsty_fault`, `cnsty_no_false`, `error_alert` |
| `LEAF.FSM.SPARSE` | The state of each check is sparsely encoded. A state value that is not valid raises an error. | `cnsty_fsm`, `error_alert` |
| `LEAF.RST.SHADOW` | A block with shadowed registers receives a second leaf reset for its shadow copies, so that one fault on a reset line does not reset both copies. | `leaf_shadow` |
| `SW_RST.CONFIG.REGWEN` | Each software reset bit has a lock bit. Once software clears the lock bit, the reset bit keeps its value. | `sw_rst_lock` |
| `SCAN.INTERSIG.MUBI` | The scan mode input carries a multi-bit code. The reset manager takes every value other than True as scan mode off. | `scan_mubi` |

The plan has no testpoint for `BUS.INTEGRITY` and `DUMP_CTRL.CONFIG.REGWEN` ([Out of scope](#out-of-scope)).

### Out of scope

* **The reset cause record and the crash dumps.**
  The reset manager records the cause of each reset in `RESET_INFO`, and it stores the crash dumps of the alert handler and of the processor.
  This plan covers the reset trees and their countermeasures.
  It therefore has no check on `RESET_INFO`, `RESET_REQ`, `ALERT_INFO` and `CPU_INFO`, or on their control registers.
* **The other registers, bus integrity and the alert test.**
  The bus host of the proofs is free, and the checks read only the two software reset registers and `ERR_CODE`.
  The plan has no check on the access rules of the other registers, on a bus request with a wrong integrity code, or on what a write to `ALERT_TEST` sends.
  The check that a fatal alert has a cause accepts an alert test write as a cause.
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
The architecture below is proposed for the FPV environment.
The testbench instantiates the `rstmgr` RTL with Earl Grey's reset tree.
It binds one top-level checker, `rstmgr_fpv_env`, to the reset manager.
The top-level checker holds every assertion, assumption and cover of the plan, and every other checker sits inside it.
A bound module is attached to the design and reads its signals, and the design itself stays unchanged.
The top-level checker reads every reset manager port and these internal signals:

* the life cycle and system root resets, which the checks compare with the requests on the `pwr_i` port (the power-on root is read at the `por_aon` bits of `resets_o`);
* the parent reset of each leaf reset, which is the input that its root drives, and the clock and the software request of each leaf reset;
* the error outputs of each consistency check;
* the values of `SW_RST_CTRL_N`, `SW_RST_REGWEN` and `ERR_CODE`.

![The FPV environment, drawn for Earl Grey: the reset manager RTL and the top-level checker bound to it, the part of the design that each checker watches, and the reset list that gives the reset wiring checker its expected values](rstmgr_fpv_tb.svg)

The top-level checker holds the TL-UL ABVIP and one checker per feature.

### TL-UL ABVIP
`tlul_abvip` is an assertion-based verification IP (ABVIP): a set of TL-UL protocol assertions for formal verification.
This environment adds it to the reset manager's bus port `tl`.
It does two jobs there:

* **Protocol rules.**
  It assumes that the host keeps the TL-UL handshake on `tl_i`.
  The opcode, the size, the address and the data are free ([Assumptions](#assumptions)).
  It asserts that the reset manager follows the TL-UL rules on `tl_o`.
  These device rules run in the Top wiring proof ([Proofs](#proofs)).
* **Bus monitor.**
  The ABVIP follows each request from the step the reset manager accepts it to the step the reset manager answers it.
  The bus monitor is the part of the ABVIP that reports this to the checkers.
  For each write it reports the address, the data and the byte mask, and whether the request is a software write.
  It decides that from the request alone (opcode, size, mask and integrity codes), never from the answer of the reset manager.

The checks of the software reset bits and of their locks read the bus monitor to know what software wrote.
They keep their own copy of the two registers from these writes.

### Feature checkers
| Checker | What it checks | Testpoints it proves | Its assertions are repeated per |
|---|---|---|---|
| Power-on reset checker | The power-on root against the power-on input: it asserts without a clock edge, and it releases only after the stretch | `por_assert`, `por_release`, `por_main` | - |
| Root reset checker | The life cycle and system roots against the requests of the power manager and the power-on root | `root_assert`, `root_release` | Tree and power domain |
| Leaf reset checker | A leaf reset against its parent reset and its software request, and its reset-active indication | `leaf_assert`, `leaf_release`, `leaf_sw_rst`, `rst_en` | Leaf reset |
| Consistency error checker | The error of a consistency check: a leaf reset that asserts without a cause raises it, and legal inputs do not; the error bits and their fatal alerts | `cnsty_fault`, `cnsty_no_false`, `cnsty_fsm`, `error_alert` | Leaf reset |
| Reset wiring checker | Each leaf reset has the root, the clock, the power domains and the software bit that the top's reset list gives it; the shadow leaf resets; the locks of the software reset bits; the reports of the root resets to the power manager; the scan reset | `module_cascade`, `root_report`, `sw_rst_ctrl`, `sw_rst_lock`, `leaf_shadow`, `scan_reset`, `scan_mubi`, and the wiring checks of `leaf_assert`, `leaf_release`, `leaf_sw_rst` and `rst_en` | Leaf reset |

The formal tool proves each copy on its own, so a failure names the exact leaf reset.
The reset wiring checker is the checker of the whole reset manager: it holds the checks that need every leaf reset, the registers or the scan inputs at once.
Each assertion has the name that the testplan gives its check and a comment that names its requirements and its testpoint.
The testpoints `power_domains` and `reset_requests` have no assertions of their own.
They follow from the checks of the testpoints above, and the testplan says how.
The requirements of the testpoint `sw_rst_blocks` are rules for the blocks that the top makes software resettable, and reviews of the top decide them.

### Fault injection
Some requirements say what the reset manager does after a fault: a leaf reset that asserts without a cause, or a check whose state takes a value that is not valid.
No legal input produces these cases.
The proofs of these requirements therefore free one signal of the design ([Abstractions](#abstractions)): the tool can drive it to any value at any time.

| Freed signal | What the check requires | Testpoints |
|---|---|---|
| The output of one leaf reset | The consistency check of the leaf reset raises its error. | `cnsty_fault` |
| The error outputs of the consistency checks | An error sets its error bit, the bit holds, and the reset manager sends the fatal alert while the bit is 1. | `cnsty_fault`, `cnsty_no_false`, `cnsty_fsm`, `error_alert` |
| The output of one shadow leaf reset | The leaf reset that it shadows does not assert. A fault on the shadowed leaf reset does not assert its shadow leaf reset either. | `leaf_shadow` |
| The state of one consistency check | A value that is not valid raises the FSM error, and the error sets `ERR_CODE.FSM_ERR`. | `cnsty_fsm` |

### Reference value sources
Each assertion compares the design with a reference value, for example the root of a leaf reset.
If a checker took such a value from the RTL, a wrong value in the RTL would be wrong on both sides, and the assertion would still pass.
The environment therefore takes its reference values from the descriptions that the RTL is generated from.

| Reference value | Where the environment takes it from |
|---|---|
| The root, the clock and the software bit of each leaf reset | The reset list of the top description, `top_earlgrey.hjson` |
| The power domains of each leaf reset, and which leaf resets are shadowed | The reset manager configuration of the top, `top_earlgrey_rstmgr.ipconfig.hjson` |
| Register offsets and field positions | The register description, `rstmgr.hjson` |
| The stretch count, the delay of the synchronizers and the number of software leaf resets | The parameters that the requirements name: [Terms](requirements.md#terms) gives each value and the line of the specification that states it |
| The True and False values of a multi-bit signal | The shared package `prim_mubi_pkg`, which both ends of each signal use |

A part of a requirement that carries the mark (*RTL*: ...) is a different case.
Such a part writes the design's present behavior down as a fixed rule, and the checker holds the design to that rule.
The environment also uses the RTL's type definitions of the ports, to connect to the design.

## Verification strategy
The proofs use abstractions, constraints and assumptions:

* An **abstraction** lets a part of the design, or its inputs, take more values than it really can, so that one proof covers more cases.
  It removes no real behavior.
* A **constraint** narrows what the proofs explore.
  Each constraint says what it leaves unchecked.
* An **assumption** is a rule that the environment makes the inputs of the reset manager follow.
  Each assumption names the document that gives the rule, or says that no specification gives it.

### Proofs
A reset travels down a chain of three links: the power-on root, the life cycle or system root, and the leaf reset, which is an output of the reset manager.
The Power-on root and Root control proofs use the whole reset manager, with checks on the corresponding roots.
The Root control proof frees the two power-on resets to separate its checks from the power-on reset logic.
The Leaf proof uses one leaf reset with its parent reset free.
A free parent reset includes every sequence that the real parent can produce, so a result under that abstraction also holds for the connected design.
The table identifies the design used by each proof and the signals it leaves free.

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
No abstraction edits the RTL.
The column Design part and setup of [Proofs](#proofs) shows which proof uses each one.

| Abstraction | Why the result holds for the design | What another check covers |
|---|---|---|
| Free clocks: the tool has one fast reference clock, and each clock of the reset manager is an input that the tool sets to 0 or 1 at every step. | Every clock ratio is among the free values, and so is every stopped clock except the always-on clock, which the assumptions keep running. A design flop still changes only on a rising edge of its own clock. | Nothing more is needed: every proof uses the free clocks. |
| A free reset from the link before: the parent reset of a root control or of a leaf reset is an input of its proof. | The real parent reset is among the values of the free one. | The proof of the link before shows what the real parent reset does, and the Top wiring proof shows which parent each leaf reset has. |
| A freed signal: the output of one leaf reset, of one shadow leaf reset, the state of one consistency check, or the error outputs of the consistency checks take any value at any time. | The freed signal can still take every value that the design gives it. | The Leaf proof checks the leaf reset without a freed signal. |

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
  The plan does not check how the alert sender answers a pair that is not complementary.
* **Held-request runs keep each software request asserted until the reset manager's own reset** (`SW_RST_CTRL_N`).
  The held-request checks of `cnsty_no_false` and the fault checks of `cnsty_fault` that use held requests use this restriction.
  After each release of the reset manager's own reset, the software writes leave a bit at 1, or clear it once and leave it cleared until the next own reset.
  In a leaf proof without registers, the software request stays released or asserts once and stays asserted; it is free while the own reset is asserted.
  The rule is on the writes, so a reset of the reset manager during a software reset is inside the proof.
  No specification says how long software must hold a software reset bit at a value, so the checks that leave the software writes free wait on that question.
  The checks that hold the request do not show the consistency checks while software changes a software reset bit more than once.

### Assumptions
Each assumption models a neighbor of the reset manager.
Every other input is free.

* **The power manager holds a request until the reset manager reports that the root of that request is asserted** (`pwr_i`, `pwr_o`).
  * **Models:** the power manager.
    No specification states this handshake, or what the reset manager reports on `pwr_o` (a specification question that the checks of `root_report` wait on).
  * **Why:** a request that ended before its root asserted would leave no reset to check.
    The forward checks of `root_assert` need no assumption in the proof: each one passes when the root asserts or the request is cleared again.
    This assumption is a premise of the requirements that those checks close.
* **The always-on clock never stops** (`clk_aon_i`).
  * **Models:** the analog sensor top, whose always-on clock is always available ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)).
  * **Why:** the power-on stretcher counts edges of the always-on clock, so the POR root releases only while that clock runs.
* **The alert handler follows the alert protocol** (`alert_rx_i`): it keeps its signal pairs complementary and follows the four-phase handshake.
  * **Models:** the alert handler ([Differential Alert Signaling](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#differential-alert-signaling)).
  * **Why:** a handler that broke the protocol would make a correct alert sender fail its checks.
* **The bus host holds each request until the reset manager takes it** (`tl_i`).
  * **Models:** the bus host, under the TL-UL handshake.
    Its requests are free, so software writes the software reset registers at any time and in any order.
  * **Why:** a host that broke the handshake would make the bus checks fail for a reason outside the reset manager.

Every other clock is free and can stop.
Each reset liveness check requires the clocks needed for its response to keep running.
Power-on release needs the AON clock, life cycle and system root release needs the io_div4 clock inputs, and leaf release needs its leaf clock.
No specification says that a clock restarts after it stops.
Checks of asynchronous assertion from a power-on input or a leaf's parent reset need no clock edge.
Software reset assertion depends on the leaf clock and the synchronization delay.
The unbounded checks that a fatal alert repeats require `clk_i` to keep running and the alert handler to complete each handshake.

The testpoint `reset_requests` has no check of its own, and its requirements follow from checks that run with free requests.
That argument has one premise, which no proof applies: for each kind of reset request, the power manager raises the requests that the summary of reset requests names ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)).
The reset manager has no life cycle or debug input, so the requirements on a kind of reset request hold only when the requests follow the summary.
The power manager handles one kind of request at a time ([Reset Recording](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md#reset-recording)).

The checker proofs do not use the assumptions that are written in the design.

### Vacuity and covers
An assertion is vacuous when its trigger never happens: it then passes without checking anything.
Covers guard against this, and every proof runs its covers before its assertions.
Every proof has at least these covers:

* **Precondition covers**, one per assertion, show that the assertion's trigger can happen.
* **Witness covers**, one per assumption, constraint and assumed contract, show that the inputs can still produce the legal behavior that it restricts, so the environment is not over-constrained.

The free clocks also have covers: each clock toggles, each clock except the always-on clock stops, and a leaf reset asserts while its own clock is stopped.
A requirement does not close while one of its covers is unreached ([Sign-off criteria per stage](#sign-off-criteria-per-stage)).

### Sign-off criteria per stage
The stages are OpenTitan's [verification stages for FPV](../../../../../doc/project_governance/development_stages.md), which give the full criteria.
A requirement closes when its checks are proven, their covers are reached, and every contract that its proof assumes is proven ([Proofs](#proofs)).
Each constraint of its proof must be lifted, or recorded with what it leaves unchecked ([Constraints](#constraints)).
A requirement is due at the stage of its testpoint.
A requirement that also names a check of a testpoint at a later stage, such as the wiring check of `leaf_shadow`, stays open until that check is proven at the later stage.
A check that waits on a specification question has no assertion to prove until the specification answers, and the description of its testpoint names the question.
The requirements that name such a check stay open, so a stage closes for them only after the answer.

| Stage | OpenTitan's main criteria | In this plan |
|---|---|---|
| V1 | The testplan is reviewed, the assertions are bound, and the main functional path is proven. | `por_assert`, `por_release`, `root_assert`, `root_release`, `leaf_assert` and `leaf_release`: the path from the power-on input and the power manager's requests to the leaf resets, which is the reset manager's main functional path. |
| V2 | Every assertion is written, the assumptions are reviewed, 90 % of the assertions are proven, and coverage is at least 90 % for code and 75 % for cone of influence. | Every other functional testpoint, and the device rules of the TL-UL ABVIP. |
| V2S | The checks of the security countermeasures pass. | The testpoints of the consistency checks, the shadow resets, the locks of the software reset bits and the scan mode input. The checks that a consistency check detects a fault wait on a specification question (the time that a check takes to detect), so this stage cannot close for the consistency checks before the answer. |
| V3 | Every assertion is proven, and code and cone-of-influence coverage are 100 %. | Every testpoint. |

## Building and running tests
The proposed [dvsim](https://github.com/lowRISC/dvsim) entry is `rstmgr_env_fpv`.
Implementation will add it to Earl Grey's formal configuration, `hw/top_earlgrey/formal/top_earlgrey_fpv_ip_cfgs.hjson`, together with the environment code and the tasks in [Proofs](#proofs).
The entry is not implemented by this plan.
Each planned assertion name includes its testpoint so that results can be mapped back to the testplan.

## Requirements
[requirements.md](requirements.md) holds the 74 requirements, for reading.
[`rstmgr_env_fpv_requirements.hjson`](../../../data/rstmgr_env_fpv_requirements.hjson) holds the same requirements in hjson format, for tools to read.
70 of them state a rule that a specification gives (kind `spec`).
The other 4 state a rule that no specification gives, and they follow the design's present behavior (kind *RTL*).
3 of the `spec` requirements mark one part of their rule in the same way.

The requirements that no check of this plan proves:

* [REQ_LC_04](requirements.md#req_lc_04), [REQ_SYS_04](requirements.md#req_sys_04) (Reset trees): No specification gives the content of the report, so the check waits until the specification settles what the reset manager reports to the power manager.
* [REQ_TOP_02](requirements.md#req_top_02) (Reset topology): With the system root asserted alone, this requirement asks the software leaves to assert, and [`REQ_LEAF_04`](requirements.md#req_leaf_04) forbids it, since the leaf table builds every software leaf on the life cycle root.

A requirement is in this list when every check that names it waits on a specification question.
The requirements of `sw_rst_blocks` are decided by a review of the top, and they are not in the list.

## Testplan
The [testplan](../../../data/rstmgr_env_fpv_testplan.hjson) lists the checks and the planned assertions of every testpoint.
