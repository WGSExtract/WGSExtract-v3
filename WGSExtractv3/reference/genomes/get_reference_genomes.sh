#!/bin/bash

# Special function to get large google drive files that have "cannot virus scan" pop-up (when >25 MB)
# Inspiration from https://stackoverflow.com/questions/25010369/wget-curl-large-file-from-google-drive
# which has python code version also; for when we switch to that for reference genome management
#  First parameter is Google Drive File ID; Second optional is (final) name of file to download
#  having the 2nd parameter helps when the filename changes or is unknown
get_googledrive_large_file() {
  ggID=$1
  ggURL='https://drive.google.com/uc?export=download'
  filename="$(curl -sc cookie.xml "${ggURL}&id=${ggID}" | grep -o '="uc-name.*</span>' | sed 's/.*">//;s/<.a> .*//')"
  # To get confirm code from initial response; tee above and use below.  Else, can get from cookie as done below
  # code=$(awk '/confirm=[A-Za-z0-9]{4}/ { split($2,arr,"=") ; print arr[2] }' RS="<" FS="&" cookie.html) ;
  code=$(awk '/_warning_/ {print $NF}' cookie.xml)
  code=${code%$'\r'} # For Win10; cygwin gawk awk adds trailing \r for some reason
  curl -Lkb cookie.xml "${ggURL}&confirm=${code}&id=${ggID}" -o "${filename}"
  if [[ ($# == 2 && ${filename} != "$2") ]]; then
    mv -f "${filename}" "$2"
  fi
  rm cookie.xml
}

# Note: can be rerun but if partial download, will not restart curl using -C option. As file exists.
# Should verify file is completely downloaded by getting size (stat --print("%s\n") file, or wc -c file, or du -m file)
# Only wc is in current cygwin64 mini-release
echo "Downloading missing reference genomes (that were not saved from a previous v2 release) ..."
[ ! -f hg38.fa.gz ] && echo Grabbing hg38 && curl -kLC - --retry 5 -o hg38.fa.gz ftp://hgdownload.soe.ucsc.edu/goldenPath/hg38/bigZips/hg38.fa.gz
[ ! -f hs37d5.fa.gz ] && echo Grabbing hs37d5 && curl -kLC - --retry 5 -o hs37d5.fa.gz ftp://ftp-trace.ncbi.nih.gov/1000genomes/ftp/technical/reference/phase2_reference_assembly_sequence/hs37d5.fa.gz
[ ! -f hs38.fa.gz ] && echo Grabbing hs38 && curl -kLC - --retry 5 -o hs38.fa.gz ftp://ftp.ncbi.nlm.nih.gov/genomes/archive/old_genbank/Eukaryotes/vertebrates_mammals/Homo_sapiens/GRCh38/seqs_for_alignment_pipelines/GCA_000001405.15_GRCh38_no_alt_analysis_set.fna.gz
[ ! -f human_g1k_v37.fasta.gz ] && echo Grabbing human_g1k_v37 && curl -kLC - --retry 5 -o human_g1k_v37.fasta.gz ftp://ftp-trace.ncbi.nih.gov/1000genomes/ftp/technical/reference/human_g1k_v37.fasta.gz
# [ ! -f hg19_wgse.fa.gz ] && get_googledrive_large_file "1O-Kb8dpG3wccfbPeClBg0oM33eT7UwYd" "hg19_wgse.fa.gz"
[ ! -f hg19_wgse.fa.gz ] && echo Grabbing hg19_wgse && curl -kLC - --retry 5 -o hg19_wgse.fa.gz 'https://api.onedrive.com/v1.0/shares/s!AgorjTSMFYpjde1tXQ1bDvCrlFo/root/content'

echo "Downloading new reference genomes (for v3 release that did not exist in v2) ..."
[ ! -f hg19.fa.gz ] && echo Grabbing hg19 && curl -kLC - --retry 5 -o hg19.fa.gz ftp://hgdownload.soe.ucsc.edu/goldenPath/hg19/bigZips/hg19.fa.gz
[[ ! -f hg19_yseq.fa.gz && ! -f hg19_yseq.fa.zip ]] && echo Grabbing hg19_yseq && curl -kLC - --retry 5 -o hg19_yseq.fa.zip http://genomes.yseq.net/WGS/ref/hg19/hg19.zip
[ ! -f Homo_sapiens.GRCh37.dna.toplevel.fa.gz ] && echo Grabbing Homo_sapiens.GRCh37.dna.toplevel && curl -kLC - --retry 5 -o Homo_sapiens.GRCh37.dna.toplevel.fa.gz ftp://ftp.ensembl.org/pub/release-75/fasta/homo_sapiens/dna/Homo_sapiens.GRCh37.75.dna.toplevel.fa.gz
[ ! -f Homo_sapiens.GRCh38.dna.toplevel.fa.gz ] && echo Grabbing Homo_sapiens.GRCh38.dna.toplevel && curl -kLC - --retry 5 -o Homo_sapiens.GRCh38.dna.toplevel.fa.gz ftp://ftp.ensembl.org/pub/release-102/fasta/homo_sapiens/dna_index/Homo_sapiens.GRCh38.dna.toplevel.fa.gz
[[ ! -f hs38DH.fa.gz && ! -f hs38DH.fa ]] && echo Grabbing hs38DH && curl -kLC - --retry 5 -o hs38DH.fa ftp://ftp-trace.ncbi.nih.gov/1000genomes/ftp/technical/reference/GRCh38_reference_genome/GRCh38_full_analysis_set_plus_decoy_hla.fa

echo
echo "If any failed; especially the four 1K Genome ones (hsXX, human_g1k_v37) from the USA NIH servers, then"
echo " rerun the installer and select a different option. Like (3) that uses the EBI UK alternate site."
echo " See the manual section 7.1 on Reference Genome installation for more information."
echo