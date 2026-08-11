# modkit

`modkit` packages Oxford Nanopore Technologies modkit for TAFFISH.

Package identity:

- name: `modkit`
- command: `taf-modkit`
- kind: `tool`
- version: `0.6.4-r1`
- TAFFISH app license: Apache-2.0
- upstream: https://github.com/nanoporetech/modkit

## What This App Packages

This app builds the official upstream `v0.6.4` Rust source and exposes the
unmodified `modkit` command. It is intended for manipulation and analysis of
modified-base calls stored in BAM/CRAM `MM`/`ML` tags, including conversion to
bedMethyl, per-read extraction, summary statistics, DMR and motif analysis.

The normal upstream CPU backend is enabled for `open-chromatin predict`. The
official model is available inside the runtime at:

```text
/opt/modkit/share/models/r1041_e82_400bps_hac_v5.2.0@v0.1.0
```

## Scope

This app supports the complete upstream CLI surface:

- `pileup`, `pileup-hemi`, `extract`, `validate`, `entropy`, `localize`, and
  `stats`
- `modbam` utilities for tag checking, adjustment, updating, probability
  sampling, summaries, hard calls, and repair
- `bedmethyl` merge, bigWig conversion, and transcript-to-genome mapping
- DMR pair, multi-sample, isoform, and transcript-site comparisons
- motif search, refinement, evaluation, comparison, and BED generation
- CPU `open-chromatin predict` with the bundled upstream model
- legacy top-level aliases retained by upstream and shell completion generation

This app does not include:

- the optional CUDA Candle or libtorch `tch` acceleration backends
- production modBAM, reference, region, GTF, truth-set, or bedMethyl data
- `samtools`, `bgzip`, `tabix`, `bedtools`, or other preprocessing commands

## Container Contents

- `modkit`: the upstream 0.6.4 executable
- `/opt/modkit/share/models/...`: the official CPU open-chromatin model
- upstream README, changelog, license, exact source provenance, dependency lock,
  and runtime package inventory
- small official upstream fixtures used only by offline packaging smoke tests

No compiler, Cargo cache, Rust source tree, or development headers remain in the
runtime image.

## Usage

Access upstream help and version:

```sh
taf-modkit -- --help
taf-modkit -- --version
```

Check a prepared modBAM before analysis:

```sh
taf-modkit modkit modbam check-tags reads.mod.bam --head 1000
```

Create a bedMethyl table from a coordinate-sorted, indexed modBAM:

```sh
taf-modkit modkit pileup reads.mod.bam sample.bedmethyl \
  --ref reference.fa --threads 8 --log-filepath pileup.log
```

Extract read-level calls:

```sh
taf-modkit modkit extract full reads.mod.bam calls.tsv \
  --ref reference.fa --threads 8
```

Run CPU open-chromatin inference with the bundled model:

```sh
taf-modkit modkit open-chromatin predict accessibility.mod.bam \
  --model /opt/modkit/share/models/r1041_e82_400bps_hac_v5.2.0@v0.1.0 \
  --output accessible.bedgraph --log-filepath predict.log
```

## Command Mode

The default command is `modkit`. Because TAFFISH automatic command mode treats
a non-option first token as an executable name, use the explicit form
`taf-modkit modkit <subcommand> ...` for upstream subcommands. Use
`taf-modkit -- --help` or `taf-modkit -- --version` when passing an
option-leading argument to the default command.

Automatic command mode remains available for packaged executables, but
`modkit` is the only scientific executable deliberately exposed by this app.

## Inputs

| Input | Meaning | Notes |
| --- | --- | --- |
| modBAM/BAM/CRAM | Reads with modified-base annotations | Most analysis expects valid `MM`/`ML`; clipped records may also require a correct `MN` tag |
| BAM/CRAM index | Random-access companion index | Required by `pileup` and other regional or parallel paths unless a command explicitly supports serial input |
| FASTA plus `.fai` | Reference sequence | Required or recommended by commands that inspect motifs, alignments, CRAM, or genomic coordinates |
| bedMethyl plus `.tbi` | Aggregated modification calls | DMR, `stats`, `localize`, and merge paths commonly require BGZF compression and a tabix index |
| BED/GTF/truth tables | Regions, transcript models, or validation truth | Exact schema is command-specific; consult the upstream long help |
| open-chromatin model directory | Model config and weights | The app supplies one official model; a compatible user model may be passed instead |

Prepare and index inputs before invoking modkit. This app intentionally does not
silently call external preprocessing programs.

## Output Notes

`pileup` writes extended bedMethyl; `extract` writes TSV; modBAM utilities write
BAM; DMR, motif, entropy, localization, and statistics commands write
command-specific BED/TSV outputs; `bedmethyl tobigwig` writes bigWig; and
`open-chromatin predict` writes bedGraph. Many commands refuse to overwrite an
existing output unless `--force` is supplied.

Use `--log-filepath`/`--log` where available. Upstream recommends retaining logs
because unusable records and invalid modified-base tags may otherwise be
reported only as skipped-data diagnostics.

## Resources, Databases, and Platform

Native images are declared for `linux/amd64` and `linux/arm64`. Thread and I/O
thread counts are upstream options; memory use depends on read depth, interval
size, batch size, and parallelism. Production references and datasets stay
external.

The bundled open-chromatin backend is portable CPU inference. Upstream notes
that the normal CPU backend is mainly practical for smaller checks; large runs
may be slow. GPU acceleration requires a separately designed GPU-enabled app
and is not activated by merely passing a device flag here.

## Boundaries

- Scientific interpretation depends on correct basecalling, alignment, tags,
  references, thresholds, motifs, regions, and experimental design.
- `pileup` 0.6.x behavior differs from older releases; read the upstream 0.6.0
  migration and limitations pages when reproducing older analyses.
- BGZF/tabix inputs must be prepared externally; ordinary gzip is not a
  substitute where an indexed BGZF file is required.
- Remote URLs, cloud credentials, and network policy are environment concerns
  and are not exercised by the offline smoke suite.
- The upstream license permits use and redistribution solely for Research
  Purposes and imposes source-availability and notice conditions. Review
  `LICENCE.txt` before use, especially for commercial work.

## Troubleshooting

- Missing or empty output: run `modbam check-tags`, inspect the retained log,
  and confirm the BAM contains usable `MM`/`ML` annotations.
- Region/index error: ensure BAM/CRAM, FASTA, or BGZF bedMethyl companion indexes
  are present beside the referenced file or pass the command's explicit index
  option.
- CRAM read failure: provide the matching reference FASTA and its `.fai`.
- Open-chromatin model error: pass the directory containing both
  `model_config.json` and `model.mpk`; the bundled model path is shown above.
- Slow or memory-heavy execution: reduce threads, I/O threads, interval/chunk
  size, or open-chromatin batch settings before scaling the dataset.

## Testing

The independent offline smoke cases cover exact identity and provenance, every
public and retained legacy interface, real pileup output, read-level extraction,
motif BED generation, modBAM validation/transformation, the new 0.6.4
bedMethyl inner-join option, bigWig generation, and real CPU open-chromatin
inference with the bundled model. These checks establish packaging integrity,
not biological validity for arbitrary data.

## License and Citation

TAFFISH app packaging: Apache-2.0.

Upstream modkit is distributed under the **Oxford Nanopore Technologies PLC
Public License v1.0**, including the Research Purposes restriction. The image
retains the complete upstream license and points to the exact `v0.6.4` source
at commit `cd85862f71d3bfc289f12adc1052a2e574c95e0f`.

Upstream does not provide a `CITATION.cff` in this release. Cite Oxford Nanopore
Technologies' modkit repository and the relevant assay/method references for
your analysis: https://github.com/nanoporetech/modkit
