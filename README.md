<div align="center">

<h1>cva6</h1>

<a href="https://github.com/OpenXiRang/xrspec"><img alt="spec" src="https://img.shields.io/badge/spec-v2.0.0-2E3440?style=flat-square"></a>
<img alt="lang" src="https://img.shields.io/badge/lang-SV-4C6A92?style=flat-square">
<a href="LICENSE-MIT"><img alt="MIT" src="https://img.shields.io/badge/MIT-5E81AC?style=flat-square"></a>
<a href="LICENSE-APACHE"><img alt="Apache-2.0" src="https://img.shields.io/badge/Apache--2.0-6D8CB5?style=flat-square"></a>
<a href="LICENSE-MULAN"><img alt="MulanPSL-2.0" src="https://img.shields.io/badge/MulanPSL--2.0-8FC6D6?style=flat-square"></a>

<sub>OpenHW's application-class RISC-V core, taken as a black box.</sub>

</div>

<hr>

<h3>Configuration</h3>

<div align="center">
<table>
<tr><th align="center" valign="middle"><small>Knob</small></th><th align="center" valign="middle"><small>Default</small></th><th align="center" valign="middle"><small>Type / Domain</small></th><th align="center" valign="middle"><small>Description</small></th></tr>
<tr><td align="center" valign="middle"><small><code>cfg</code></small></td><td align="center" valign="middle"><small><code>cv64a6_imafdc_sv39</code></small></td><td align="center" valign="middle"><small><code>['cv64a6_imafdc_sv39', 'cv32a60x', 'cv32a65x', 'cv32a6_ima_sv32_fpga', 'cv32a6_imac_sv32', 'cv64a60ax', 'cv64a6_imafdc_sv39_hpdcache', 'cv64a6_imafdc_sv39_hpdcache_wb', 'cv64a6_imafdc_sv39_openpiton', 'cv64a6_imafdc_sv39_wb', 'cv64a6_imafdch_sv39', 'cv64a6_imafdch_sv39_wb']</code></small></td><td align="center" valign="middle"><small>Parameter cfg</small></td></tr>
<tr><td align="center" valign="middle"><small><code>dataUserWidth</code></small></td><td align="center" valign="middle"><small><code>64</code></small></td><td align="center" valign="middle"><small><code>[1, 12, 32, 64]</code></small></td><td align="center" valign="middle"><small>Parameter dataUserWidth</small></td></tr>
<tr><td align="center" valign="middle"><small><code>fetchUserWidth</code></small></td><td align="center" valign="middle"><small><code>64</code></small></td><td align="center" valign="middle"><small><code>[1, 12, 32, 64]</code></small></td><td align="center" valign="middle"><small>Parameter fetchUserWidth</small></td></tr>
</table>
</div>

<hr>

<h3>Usage</h3>

```console
$ ran lint cva6
$ ran test cva6
$ ran export cva6 -f rdl
```

<hr>

<h3>License</h3>

Licensed under [MIT](LICENSE-MIT), [Apache-2.0](LICENSE-APACHE), or [MulanPSL-2.0](LICENSE-MULAN).
