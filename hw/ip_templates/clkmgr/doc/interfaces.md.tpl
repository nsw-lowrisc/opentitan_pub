<%
from ipgen.manager_split import (clkmgr_out_clks, clkmgr_generated_clks, clkmgr_routed_nets,
                                 clkmgr_split_srcs)
# The same helpers build the structs in clkmgr_pkg.sv, so the fields listed here match them.
primary_srcs, aon_src = clkmgr_split_srcs(src_clks)
aon = aon_src['name']
generated = {part: clkmgr_generated_clks(typed_clocks, src_clks, part)
             for part in ('primary', 'secondary')}
outputs = {part: clkmgr_out_clks(typed_clocks, part) for part in ('primary', 'secondary')}
p2s_nets = clkmgr_routed_nets(typed_clocks, src_clks, 'secondary')
s2p_cg_en = [clk for clk in generated['secondary'] if clk not in outputs['primary']]

def code_list(names):
    return ', '.join(f'`{name}`' for name in names)
%>\
# Hardware Interfaces

<!-- BEGIN CMDGEN util/regtool.py --interfaces ./hw/top_${topname}/ip_autogen/clkmgr/data/clkmgr.hjson -->
<!-- END CMDGEN -->

${"##"} Signals Between the Partitions

The clock manager has a primary and a secondary partition, connected inside the clock manager by `intraip_s2p`, from the secondary to the primary, and `intraip_p2s`, from the primary to the secondary.
The fields of these bundles, and of the clock outputs, in top_${topname} are as follows.

${"###"} Clock Outputs

| Port               | Fields |
| ------------------ | ------ |
| `clocks`           | ${code_list(outputs['primary'])} |
| `clocks_secondary` | ${code_list(outputs['secondary'])} |

Each field of `cg_en` is the clock gating indication of one of these clocks, named after the clock without `clk_`.

${"###"} `intraip_s2p`

| Field | Description |
| ----- | ----------- |
| `scanmode` | The scan mode, which enters the secondary partition only. |
| `clk_${aon}` | The clock from the always-on source, gated. It stops while the Main power domain is powered down. |
% for clk in s2p_cg_en:
| `cg_en_${clk.split('clk_')[-1]}` | The clock gating indication of `${clk}`, which the secondary partition generates. The primary partition outputs it in `cg_en`. |
% endfor
% for root in parent_child_clks:
| `${root}_ip_clk_en` | The power manager's clock enable request for the ${root} source clock. |
% endfor

${"###"} `intraip_p2s`

| Field | Description |
| ----- | ----------- |
% for net, info in p2s_nets.items():
| `${net}` | Used in the Aon power domain as ${code_list(info['clocks'])}. |
% endfor
% for root in parent_child_clks:
| `${root}_status` | The status of the ${root} root gate, for the power manager. |
% endfor
