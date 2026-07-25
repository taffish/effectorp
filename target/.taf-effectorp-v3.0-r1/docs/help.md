effectorp 3.0-r1

Purpose:
  Run commit-pinned EffectorP 3.0 to classify secreted fungal or oomycete
  proteins as cytoplasmic, apoplastic, dual-localized, or non-effectors.

Usage:
  taf-effectorp -- -h
  taf-effectorp -i SECRETED_PROTEINS.fasta [OPTIONS]
  taf-effectorp effectorp -i SECRETED_PROTEINS.fasta [OPTIONS]

Common workflows:
  taf-effectorp -i secreted.fasta -o predictions.tsv
  taf-effectorp -i secreted.fasta -o predictions.tsv \
    -E effectors.fasta -N non-effectors.fasta
  taf-effectorp -f -i fungal-secreted.fasta -o fungal-predictions.tsv

Main upstream options:
  -i FILE    Required non-empty protein FASTA input.
  -f         Use the fungal-specific cytoplasmic model.
  -o FILE    Write a tab-delimited table for all predictions.
  -E FILE    Write predicted effectors as FASTA.
  -N FILE    Write predicted non-effectors as FASTA.
  -h         Show upstream EffectorP help.

Packaged commands:
  effectorp     Stable command for the upstream EffectorP.py entry point.
  EffectorP.py  Alias that invokes the original upstream script via Python.
  python3       Python runtime.
  java          Java runtime used by bundled WEKA 3.8.4.

Upstream help and identity:
  taf-effectorp -- -h
  taf-effectorp EffectorP.py -h
  taf-effectorp grep -F upstream_commit= \
    /opt/effectorp/share/provenance/source.txt

Inputs:
  Protein FASTA must contain proteins already predicted or observed to be
  secreted from a fungal or oomycete plant pathogen.

  EffectorP is not a secretome predictor. Run a suitable secretion and
  transmembrane-filtering step before EffectorP. It is not trained for
  bacterial, nematode, insect, or plant effector prediction.

Key outputs:
  stdout   Progress, human-readable predictions, counts, and percentages.
  -o FILE  Tab-delimited predictions for every input protein.
  -E FILE  FASTA of predicted effectors with probability annotations.
  -N FILE  FASTA of predicted non-effectors with probability annotations.

  Existing -o, -E, and -N files are overwritten. Upstream probabilities are
  rough estimates and should not be treated as a universal evidence cutoff.

Platform and resources:
  Native linux/amd64 and linux/arm64 CPU execution are supported.
  All 90 prediction models and WEKA 3.8.4 are bundled.
  Java is a trimmed headless runtime for EffectorP, not a WEKA GUI runtime.
  No database, model download, network, GPU, MPI, or persistent cache is used.

Version note:
  Upstream has no stable 3.0 tag or Release. This app packages the 3.0 main
  snapshot at commit 157a99d54c9ee02101c6b7a4ed5fb55d69193f18.
  The only upstream tag is the older v3.0.0-beta prerelease. The pinned main
  snapshot includes later duplicate-ID, terminal-* and output fixes.

Boundaries:
  Input is file based; stdin and compressed FASTA are not accepted upstream.
  Candidate-effector calls require biological and experimental validation.
  SignalP, Phobius, TMHMM, TMbed, expression analysis, and localization tools
  are separate steps and are not bundled.

Detailed documentation:
  https://github.com/taffish/effectorp
  https://effectorp.csiro.au/instructions.html
  https://github.com/JanaSperschneider/EffectorP-3.0

Wrapper options:
  taf-effectorp --help       Show this TAFFISH help.
  taf-effectorp --version    Show TAFFISH package version 3.0-r1.
  taf-effectorp --compile    Print the generated wrapper shell.
  taf-effectorp -- -h        Pass -h to the default upstream command.

License and citation:
  TAFFISH packaging is Apache-2.0. EffectorP is GPLv3-or-later with CSIRO
  terms; bundled WEKA 3.8.4 is GPLv3; OpenJDK is GPLv2 with the Classpath
  Exception. License texts and exact source are retained in the image.

  Cite Sperschneider J and Dodds PN, Mol Plant Microbe Interact 2022,
  doi:10.1094/MPMI-08-21-0201-R, PMID:34698534.
