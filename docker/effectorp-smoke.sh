#!/bin/sh
set -eu

APP_ROOT=/opt/effectorp
SOURCE_SHA256=b2219812660b0e8b4f3380831cf4c7d304bb85f508214bcdcf22673580a5ea5b
UPSTREAM_COMMIT=157a99d54c9ee02101c6b7a4ed5fb55d69193f18
WEKA_JAR_SHA256=fa3f39ad5ab77e665d56b7be162d85cf3838ecc8996059cc7454cbf752b9cc4c

cleanup_dir() {
    if [ -n "${tmp_dir:-}" ]; then
        rm -rf "${tmp_dir}"
    fi
}

identity() {
    tmp_dir="$(mktemp -d /tmp/taf-effectorp-identity.XXXXXX)"
    trap cleanup_dir EXIT HUP INT TERM

    grep -Fx "upstream_commit=${UPSTREAM_COMMIT}" \
        "${APP_ROOT}/share/provenance/source.txt" >/dev/null
    grep -Fx "source_sha256=${SOURCE_SHA256}" \
        "${APP_ROOT}/share/provenance/source.txt" >/dev/null
    grep -Fx "stable_release_tag=none" \
        "${APP_ROOT}/share/provenance/source.txt" >/dev/null
    grep -Fx "existing_prerelease_tag=v3.0.0-beta" \
        "${APP_ROOT}/share/provenance/source.txt" >/dev/null
    grep -Fx "runtime_model_files=90" \
        "${APP_ROOT}/share/provenance/source.txt" >/dev/null

    source_archive="${APP_ROOT}/share/source/EffectorP-3.0-${UPSTREAM_COMMIT}.tar.gz"
    echo "${SOURCE_SHA256}  ${source_archive}" | sha256sum -c - >/dev/null
    echo "${WEKA_JAR_SHA256}  ${APP_ROOT}/weka-3-8-4/weka.jar" \
        | sha256sum -c - >/dev/null

    test -s "${APP_ROOT}/share/licenses/effectorp/LICENCE.txt"
    test -s "${APP_ROOT}/share/licenses/effectorp/COPYING.txt"
    test -s "${APP_ROOT}/share/licenses/weka/COPYING"
    test -s "${APP_ROOT}/share/licenses/taffish/LICENSE"
    test -s /opt/java/legal/java.base/LICENSE
    test -s /opt/java/legal/java.base/ADDITIONAL_LICENSE_INFO
    grep -F "GNU Classpath Exception" \
        /opt/java/legal/java.base/ADDITIONAL_LICENSE_INFO >/dev/null
    test "$(find "${APP_ROOT}" -type f -name '*.model' | wc -l)" -eq 90
    if find "${APP_ROOT}"/TrainingData_* -type f ! -name '*.model' \
        | grep -q .; then
        echo "Unexpected non-runtime training files in the final image" >&2
        exit 1
    fi

    effectorp -h >"${tmp_dir}/help.txt" 2>&1
    grep -F "EffectorP 3.0: Prediction of apoplastic and cytoplasmic effectors" \
        "${tmp_dir}/help.txt" >/dev/null
    grep -F -- "-f : run in fungal mode" "${tmp_dir}/help.txt" >/dev/null
    EffectorP.py -h >"${tmp_dir}/script-help.txt" 2>&1
    grep -F "Usage for EffectorP 3.0" "${tmp_dir}/script-help.txt" >/dev/null

    java -cp "${APP_ROOT}/weka-3-8-4/weka.jar" weka.core.Version \
        >"${tmp_dir}/weka-version.txt"
    grep -Fx "3.8.4" "${tmp_dir}/weka-version.txt" >/dev/null

    PYTHONPYCACHEPREFIX="${tmp_dir}/pycache" \
        python3 -m py_compile \
        "${APP_ROOT}/EffectorP.py" \
        "${APP_ROOT}/functions.py"

    ldd "$(command -v python3)" >"${tmp_dir}/python-ldd.txt"
    java_path="$(readlink -f "$(command -v java)")"
    ldd "${java_path}" >"${tmp_dir}/java-ldd.txt"
    if grep -F "not found" \
        "${tmp_dir}/python-ldd.txt" \
        "${tmp_dir}/java-ldd.txt"; then
        exit 1
    fi

    cleanup_dir
    trap - EXIT HUP INT TERM
    echo "EffectorP smoke identity: ok"
}

standard() {
    tmp_dir="$(mktemp -d /tmp/taf-effectorp-standard.XXXXXX)"
    trap cleanup_dir EXIT HUP INT TERM

    python3 - \
        "${APP_ROOT}/share/testdata/Effectors.fasta" \
        "${tmp_dir}/snapshot-regression.fasta" <<'PY'
from pathlib import Path
import sys

source = Path(sys.argv[1])
target = Path(sys.argv[2])
records = []
header = None
sequence = []

for line in source.read_text(encoding="utf-8").splitlines():
    if line.startswith(">"):
        if header is not None:
            records.append((header, "".join(sequence)))
        header = line[1:]
        sequence = []
    else:
        sequence.append(line.strip())
if header is not None:
    records.append((header, "".join(sequence)))

records[1] = (records[0][0], records[1][1])
with target.open("w", encoding="utf-8") as handle:
    for record_header, record_sequence in records:
        handle.write(f">{record_header}\n{record_sequence}*\n")
PY

    effectorp \
        -i "${tmp_dir}/snapshot-regression.fasta" \
        -o "${tmp_dir}/predictions.tsv" \
        -E "${tmp_dir}/effectors.fasta" \
        -N "${tmp_dir}/non-effectors.fasta" \
        >"${tmp_dir}/run.log" 2>&1

    test -s "${tmp_dir}/predictions.tsv"
    test -s "${tmp_dir}/effectors.fasta"
    test -s "${tmp_dir}/non-effectors.fasta"
    grep -F "# Identifier" "${tmp_dir}/predictions.tsv" >/dev/null
    test "$(grep -c '^AvrM Melampsora lini' "${tmp_dir}/predictions.tsv")" -eq 2
    grep -F "Cytoplasmic effector" "${tmp_dir}/predictions.tsv" >/dev/null
    grep -F "Apoplastic effector" "${tmp_dir}/predictions.tsv" >/dev/null
    grep -F "Non-effector" "${tmp_dir}/predictions.tsv" >/dev/null
    test "$(grep -c '^>' "${tmp_dir}/effectors.fasta")" -eq 7
    test "$(grep -c '^>' "${tmp_dir}/non-effectors.fasta")" -eq 2
    if grep -F '*' "${tmp_dir}/effectors.fasta" "${tmp_dir}/non-effectors.fasta"; then
        echo "Terminal stop markers were not removed" >&2
        exit 1
    fi
    grep -F "All done." "${tmp_dir}/run.log" >/dev/null
    grep -F "Number of predicted effectors: 7" "${tmp_dir}/run.log" >/dev/null

    cleanup_dir
    trap - EXIT HUP INT TERM
    echo "EffectorP smoke standard: ok"
}

fungal() {
    tmp_dir="$(mktemp -d /tmp/taf-effectorp-fungal.XXXXXX)"
    trap cleanup_dir EXIT HUP INT TERM

    effectorp \
        -f \
        -i "${APP_ROOT}/share/testdata/Effectors.fasta" \
        -o "${tmp_dir}/fungal-predictions.tsv" \
        >"${tmp_dir}/run.log" 2>&1

    test -s "${tmp_dir}/fungal-predictions.tsv"
    grep -F "# Identifier" "${tmp_dir}/fungal-predictions.tsv" >/dev/null
    test "$(grep -vc '^#' "${tmp_dir}/fungal-predictions.tsv")" -eq 9
    grep -F "AvrM Melampsora lini" \
        "${tmp_dir}/fungal-predictions.tsv" >/dev/null
    grep -F "NOTE: EffectorP was run in fungal mode." \
        "${tmp_dir}/run.log" >/dev/null
    grep -F "All done." "${tmp_dir}/run.log" >/dev/null

    cleanup_dir
    trap - EXIT HUP INT TERM
    echo "EffectorP smoke fungal: ok"
}

case "${1:-}" in
    identity)
        identity
        ;;
    standard)
        standard
        ;;
    fungal)
        fungal
        ;;
    all)
        identity
        standard
        fungal
        ;;
    *)
        echo "Usage: $0 {identity|standard|fungal|all}" >&2
        exit 2
        ;;
esac
