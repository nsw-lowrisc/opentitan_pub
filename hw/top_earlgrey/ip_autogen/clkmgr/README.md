# Clock Manager HWIP Technical Specification
<!-- BEGIN CMDGEN util/mdbook_regression_links.py --hjson hw/top_earlgrey/ip_autogen/clkmgr/data/clkmgr.hjson --top earlgrey -->
| Regression | Version | [Stages](https://opentitan.org/book/doc/project_governance/development_stages.html) | Results |
|-|-|-|-|
 [`clkmgr`](https://dashboard.reports.lowrisc.org/opentitan/earlgrey/dashboard.html) | 2.0.0 | D1, V1 | ![](https://dashboard.reports.lowrisc.org/opentitan/earlgrey/badge/clkmgr/test.svg) ![](https://dashboard.reports.lowrisc.org/opentitan/earlgrey/badge/clkmgr/passing.svg) ![](https://dashboard.reports.lowrisc.org/opentitan/earlgrey/badge/clkmgr/functional.svg) ![](https://dashboard.reports.lowrisc.org/opentitan/earlgrey/badge/clkmgr/code.svg) |

This IP has been taped out in Earl Grey 1.0.0. The corresponding documentation and regression results can be found [here](https://opentitan.org/earlgrey_1.0.0/book/hw/top_earlgrey/ip_autogen/clkmgr/index.html).

<!-- END CMDGEN -->

# Overview

This document specifies the functionality of the OpenTitan clock manager.

## Features

- Attribute based controls of OpenTitan clocks.
- Minimal software clock controls to reduce risks in clock manipulation.
- External clock switch support.
- Clock frequency/time-out measurement.
- Split into a primary and a secondary partition, which a top can place in different power domains, so that the primary partition can be powered down during deep sleep:
  - The primary partition contains all high-frequency logic: clock division, root/software/transactional gating, frequency measurement, and the CSRs.
  - The secondary partition:
    - Receives the clock from the always-on source.
    - Buffers and outputs the clocks from the always-on source for the Aon power domain.
    - Passes on the clocks from the Main power domain to the Aon power domain, buffering the ungated ones, when the primary partition is in the Main power domain.
    - Gates the copy of the always-on clock for the primary partition.
  - The CSRs lose their values during deep sleep, see [Integration](#integration).

## Supported Parameter Sets

The clock manager is generated for each top from its configuration, as [Capabilities and Configuration](doc/theory_of_operation.md#capabilities-and-configuration) describes.
Only the configurations of the following tops are planned to be verified and signed off.
The supported tops have two power domains: Aon, which is always on, and Main, which powers down in a deep sleep.
The rest of the documentation refers to them by these names.

| Top                                                                 | Primary partition power domain | Secondary partition power domain | Primary partition resets | Divided clocks | External clock bypass |
| ------------------------------------------------------------------- | ------------------------------ | -------------------------------- | ------------------------ | -------------- | --------------------- |
| [Earl Grey](../../../top_earlgrey/ip_autogen/clkmgr/README.md)      | Main                           | Aon                              | Main                     | `io_div4`      | Yes                   |
| [Darjeeling](../../../top_darjeeling/ip_autogen/clkmgr/README.md)   | Aon                            | Aon                              | Main                     | None           | No                    |

## Integration

- Partitions: a top places the primary partition in the power domain given by `domain` on the clock manager's entry in its modules, and the secondary partition in the one given by `domain_secondary`.
  topgen connects the two partitions through `intraip_s2p` and `intraip_p2s`, see [Signals Between the Partitions](doc/interfaces.md#signals-between-the-partitions).
- Power manager: it drives `main_pd_aon_clk_en`, which gates the copy of the clock from the always-on source for the primary partition.
  It opens the gate before it releases the clamp of the Main power domain, and closes the gate no later than the clamp asserts.
- Scan: the scan mode enters the secondary partition only, and reaches the primary partition through `intraip_s2p`.
- Deep sleep: the primary partition takes its resets from the Main variant of `por` and `life cycle`, so its CSRs return to their reset values during deep sleep, including [`RECOV_ERR_CODE`](doc/registers.md#recov_err_code) and [`FATAL_ERR_CODE`](doc/registers.md#fatal_err_code).
  Software should read the error codes before entering deep sleep, and should reinitialise the CSRs it uses after returning from it, see the [programmer's guide](doc/programmers_guide.md#deep-sleep).
