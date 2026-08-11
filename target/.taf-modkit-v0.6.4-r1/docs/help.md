modkit 0.6.4-r1

Purpose:
  Analyze modified-base calls in modBAM files. The app provides pileup,
  extraction, tag manipulation, statistics, DMR, motif, bedMethyl, validation,
  entropy, localization, and CPU open-chromatin prediction functions.

Start here:
  1. Prepare a coordinate-sorted BAM/CRAM with valid MM/ML tags.
  2. Create the BAM/CRAM index and the matching reference FASTA index.
  3. Check tags before analysis:
       taf-modkit modkit modbam check-tags reads.mod.bam --head 1000
  4. Run pileup or another analysis command and retain its log.

Usage:
  taf-modkit -- --help
  taf-modkit -- --version
  taf-modkit modkit <subcommand> [options]

Common workflows:
  taf-modkit modkit pileup reads.mod.bam sample.bedmethyl \
    --ref reference.fa --threads 8 --log-filepath pileup.log
  taf-modkit modkit extract full reads.mod.bam calls.tsv \
    --ref reference.fa --threads 8
  taf-modkit modkit motif bed reference.fa CG 0 > cg-sites.bed
  taf-modkit modkit bedmethyl tobigwig sample.bedmethyl sample.bw \
    --mod-code m -g reference.fa.fai

Command groups:
  pileup, pileup-hemi       Make single- or double-strand bedMethyl tables.
  extract                   Write full, called, or per-read modification TSVs.
  modbam                    Check, adjust, update, call, summarize, or repair tags.
  bedmethyl                 Merge, convert to bigWig, or map transcript coordinates.
  dmr                       Pair, multi-sample, isoform, or transcript-site tests.
  motif                     Search, refine, evaluate, compare, or emit motif BED.
  validate                  Compare modBAM calls with ground-truth BED records.
  entropy/localize/stats    Summarize modification patterns over windows or regions.
  open-chromatin            Predict accessible regions from exogenous 6mA signal.

Open-chromatin CPU example:
  taf-modkit modkit open-chromatin predict accessibility.mod.bam \
    --model /opt/modkit/share/models/r1041_e82_400bps_hac_v5.2.0@v0.1.0 \
    --output accessible.bedgraph --log-filepath predict.log

Inputs:
  BAM/CRAM       Modified reads; most paths require valid MM/ML tags.
  BAI/CSI/CRAI   Companion index for regional and parallel access.
  FASTA + FAI    Matching reference for CRAM, motifs, and genomic coordinates.
  bedMethyl+TBI  BGZF-compressed, tabix-indexed input for many region/DMR paths.
  BED/GTF        Command-specific regions, truth sets, or transcript models.

Key outputs:
  bedMethyl/BED/bedGraph/bigWig  Aggregated or track-oriented results.
  BAM                            Adjusted, called, updated, or repaired modBAM.
  TSV                            Read calls, summaries, statistics, and DMR tables.
  Logs                           Skipped records, invalid tags, warnings, and progress.

Important boundaries:
  samtools, bgzip, tabix, and bedtools are not packaged; prepare inputs separately.
  Ordinary gzip does not replace indexed BGZF where a command requires tabix.
  The packaged open-chromatin backend is CPU-only; CUDA/libtorch are not included.
  Production data, references, truth sets, regions, and GTF files are not included.
  Scientific validity depends on basecalling, alignment, tags, thresholds, and design.
  Upstream use is restricted to Research Purposes by the ONT Public License v1.0.

Troubleshooting:
  Empty result: run modbam check-tags and inspect --log-filepath output.
  Index error: confirm companion indexes and reference names match the input.
  CRAM error: pass the matching reference FASTA and keep its .fai beside it.
  Model error: the model directory needs model_config.json and model.mpk.
  Resource pressure: reduce threads, I/O threads, interval/chunk, or batch size.

Detailed documentation:
  https://github.com/taffish/modkit
  https://nanoporetech.github.io/modkit/advanced_usage.html

Wrapper options:
  taf-modkit --help       Show this TAFFISH help.
  taf-modkit --version    Show TAFFISH wrapper version.
  taf-modkit --compile    Print generated wrapper shell code.
  taf-modkit -- --help    Pass --help to the default modkit command.

Notes:
  Use "taf-modkit modkit <subcommand> ..." for upstream subcommands.
  Review upstream LICENCE.txt before use, especially for commercial activity.
