#!/bin/sh
set -eu

MODE="${1:-}"
TMP_ROOT="${2:-/tmp/taf-modkit-smoke-$$}"
DATA=/opt/modkit/share/testdata
MODEL=/opt/modkit/share/models/r1041_e82_400bps_hac_v5.2.0@v0.1.0

fail() {
    echo "modkit smoke: $*" >&2
    exit 1
}

fresh_workdir() {
    rm -rf "$TMP_ROOT"
    mkdir -p "$TMP_ROOT"
    trap 'rm -rf "$TMP_ROOT"' EXIT HUP INT TERM
}

check_usage() {
    help_file="$TMP_ROOT/help.txt"
    "$@" --help >"$help_file" 2>&1
    grep -F 'Usage:' "$help_file" >/dev/null || \
        fail "missing Usage marker for: $*"
}

identity_check() {
    fresh_workdir
    modkit --version >"$TMP_ROOT/version.txt" 2>&1
    grep -Fx 'modkit 0.6.4' "$TMP_ROOT/version.txt" >/dev/null
    grep -Fx 'upstream_commit=cd85862f71d3bfc289f12adc1052a2e574c95e0f' \
        /opt/modkit/share/provenance/source.txt >/dev/null
    grep -Fx 'source_sha256=0197d49c0313551c1bb4fd6399a6ee4e44abb2233c9704bed2019389bee2fd61' \
        /opt/modkit/share/provenance/source.txt >/dev/null
    grep -Fx 'cargo_lock_sha256=c7fc96d5c75961ac65f3b507baf044354c297dca8e8570b6aff2d026f3be3e6a' \
        /opt/modkit/share/provenance/source.txt >/dev/null
    grep -F 'Research Purposes' \
        /opt/modkit/share/licenses/modkit/LICENCE.txt >/dev/null
    test -s "$MODEL/model_config.json"
    test -s "$MODEL/model.mpk"
    test -s /opt/modkit/share/provenance/Cargo.lock
    test -s /opt/modkit/share/provenance/debian-packages.tsv
    ldd "$(command -v modkit)" >"$TMP_ROOT/ldd.txt" 2>&1
    if grep -F 'not found' "$TMP_ROOT/ldd.txt" >/dev/null; then
        cat "$TMP_ROOT/ldd.txt" >&2
        fail 'missing dynamic library'
    fi
    modkit generate-shell-completions bash >"$TMP_ROOT/modkit.bash"
    test -s "$TMP_ROOT/modkit.bash"
}

interfaces_check() {
    fresh_workdir
    check_usage modkit
    check_usage modkit pileup
    check_usage modkit adjust-mods
    check_usage modkit update-tags
    check_usage modkit sample-probs
    check_usage modkit summary
    check_usage modkit call-mods
    check_usage modkit extract
    check_usage modkit extract full
    check_usage modkit extract calls
    check_usage modkit extract read-stats
    check_usage modkit repair
    check_usage modkit dmr
    check_usage modkit dmr pair
    check_usage modkit dmr multi
    check_usage modkit dmr isoform
    check_usage modkit dmr compare-tx-sites
    check_usage modkit pileup-hemi
    check_usage modkit validate
    check_usage modkit find-motifs
    check_usage modkit motif
    check_usage modkit motif search
    check_usage modkit motif refine
    check_usage modkit motif evaluate
    check_usage modkit motif bed
    check_usage modkit motif compare
    check_usage modkit entropy
    check_usage modkit localize
    check_usage modkit stats
    check_usage modkit bedmethyl
    check_usage modkit bedmethyl merge
    check_usage modkit bedmethyl tobigwig
    check_usage modkit bedmethyl map-to-genome
    check_usage modkit modbam
    check_usage modkit modbam check-tags
    check_usage modkit modbam adjust-mods
    check_usage modkit modbam update-tags
    check_usage modkit modbam sample-probs
    check_usage modkit modbam summary
    check_usage modkit modbam call-mods
    check_usage modkit modbam repair
    check_usage modkit open-chromatin
    check_usage modkit open-chromatin predict
    check_usage modkit bm
    check_usage modkit mb
    check_usage modkit oc
    check_usage modkit localise
    modkit bedmethyl merge --help >"$TMP_ROOT/merge-help.txt" 2>&1
    grep -F -- '--min-samples' "$TMP_ROOT/merge-help.txt" >/dev/null
    modkit open-chromatin predict --help >"$TMP_ROOT/oc-help.txt" 2>&1
    grep -F -- '--model' "$TMP_ROOT/oc-help.txt" >/dev/null
}

pileup_check() {
    fresh_workdir
    modkit pileup \
        -i 25 \
        --no-filtering \
        "$DATA/bc_anchored_10_reads.sorted.bam" \
        "$TMP_ROOT/pileup.bed"
    test -s "$TMP_ROOT/pileup.bed"
    cmp "$DATA/modbam.modpileup_nofilt.methyl.bed" \
        "$TMP_ROOT/pileup.bed"
}

extract_check() {
    fresh_workdir
    modkit extract full \
        "$DATA/bc_anchored_10_reads.sorted.bam" \
        "$TMP_ROOT/extract.tsv" \
        -i 25 \
        --force
    test -s "$TMP_ROOT/extract.tsv"
    head -n 1 "$TMP_ROOT/extract.tsv" | grep -F 'read_id' >/dev/null
    test "$(wc -l < "$TMP_ROOT/extract.tsv")" -gt 10
    modkit motif bed "$DATA/CGI_ladder_3.6kb_ref.fa" CG 0 \
        >"$TMP_ROOT/cg.bed"
    test -s "$TMP_ROOT/cg.bed"
    grep -F 'oligo_1512_adapters' "$TMP_ROOT/cg.bed" >/dev/null
}

modbam_check() {
    fresh_workdir
    modkit modbam check-tags \
        "$DATA/bc_anchored_10_reads.sorted.bam" \
        --head 10 \
        >"$TMP_ROOT/check-tags.txt" 2>&1
    grep -F 'num PASS records' "$TMP_ROOT/check-tags.txt" >/dev/null
    modkit modbam adjust-mods \
        "$DATA/bc_anchored_10_reads.sorted.bam" \
        "$TMP_ROOT/adjusted.bam" \
        --ignore h
    test -s "$TMP_ROOT/adjusted.bam"
    modkit modbam check-tags "$TMP_ROOT/adjusted.bam" --head 10 \
        >"$TMP_ROOT/adjusted-tags.txt" 2>&1
    grep -F 'num PASS records' "$TMP_ROOT/adjusted-tags.txt" >/dev/null
}

bedmethyl_check() {
    fresh_workdir
    printf 'chr20\t64444167\n' >"$TMP_ROOT/sizes.tsv"
    input="$DATA/lung_00733-m_primary-tumour_5mc-5hmc_chr20_cpg_pileup.bed.gz"
    modkit bedmethyl merge \
        "$input" "$input" \
        -g "$TMP_ROOT/sizes.tsv" \
        -o "$TMP_ROOT/merged.bed" \
        --force \
        --min-samples all
    test -s "$TMP_ROOT/merged.bed"
    grep -F 'chr20' "$TMP_ROOT/merged.bed" >/dev/null
    modkit bedmethyl tobigwig \
        "$TMP_ROOT/merged.bed" \
        "$TMP_ROOT/methylation.bw" \
        --mod-code C \
        -g "$TMP_ROOT/sizes.tsv" \
        --suppress-progress
    test -s "$TMP_ROOT/methylation.bw"
}

open_chromatin_check() {
    fresh_workdir
    modkit open-chromatin predict \
        "$DATA/cs_test_hac52.bam" \
        -o "$TMP_ROOT/open-chromatin.bg" \
        --super-batch-size 1 \
        --batch-size 16 \
        --force \
        --model "$MODEL" \
        --region 'chr19:12,936,464-12,940,246' \
        --suppress-progress
    test -s "$TMP_ROOT/open-chromatin.bg"
    head -n 1 "$TMP_ROOT/open-chromatin.bg" | \
        grep -F '#chrom' >/dev/null
    awk '
      BEGIN { n = 0 }
      /^#/ { next }
      {
        if ($1 != "chr19" || $2 >= $3 || $4 < 0 || $4 > 1) exit 1
        n++
      }
      END { if (n < 20) exit 1 }
    ' "$TMP_ROOT/open-chromatin.bg"
}

buildtime_check() {
    fresh_workdir
    modkit --version >"$TMP_ROOT/version.txt" 2>&1
    grep -Fx 'modkit 0.6.4' "$TMP_ROOT/version.txt" >/dev/null
    modkit --help >"$TMP_ROOT/help.txt" 2>&1
    grep -F 'open-chromatin' "$TMP_ROOT/help.txt" >/dev/null
    modkit pileup \
        -i 25 \
        --no-filtering \
        "$DATA/bc_anchored_10_reads.sorted.bam" \
        "$TMP_ROOT/pileup.bed"
    cmp "$DATA/modbam.modpileup_nofilt.methyl.bed" \
        "$TMP_ROOT/pileup.bed"
    modkit open-chromatin predict \
        "$DATA/cs_test_hac52.bam" \
        -o "$TMP_ROOT/dryrun.bg" \
        --model "$MODEL" \
        --region 'chr19:12,936,464-12,940,246' \
        --dryrun \
        --suppress-progress
}

case "$MODE" in
    identity) identity_check ;;
    interfaces) interfaces_check ;;
    pileup) pileup_check ;;
    extract) extract_check ;;
    modbam) modbam_check ;;
    bedmethyl) bedmethyl_check ;;
    open-chromatin) open_chromatin_check ;;
    buildtime) buildtime_check ;;
    *)
        fail 'usage: modkit-smoke.sh {identity|interfaces|pileup|extract|modbam|bedmethyl|open-chromatin|buildtime} [tmp-root]'
        ;;
esac

echo "modkit smoke ${MODE}: PASS"
