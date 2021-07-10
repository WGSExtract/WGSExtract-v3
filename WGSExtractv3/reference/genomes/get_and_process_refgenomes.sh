#!/bin/bash
#
# Merger of function previously in end of Upgrade_UbuntuLinux.sh, get_reference_genomes.sh and the 14 individual
#  get_and_process_refgenname.sh files. Simplified Upgrade to simply call this script.  Any presented selection
#  menu comes from here.  Needed to provide one-click, command window control for users struggling with reference
#  genome downloads. Some even in North America are showing issues with the NIH server. Most still seem to operate
#  fine with the typical "All" that uses the NIH server for the 1K genome models.
#
# Part of the Reference Genome package in WGS Extract (https://wgsextract.github.io/)
#
# Copyright (c) 2021 Randy Harr
#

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

# This selection and the options All or None (as shown) is what was in the original v3 release). We have added the other
# options and change in processing to help those having trouble downloading from the NIH servers. More in EU have the issue
# than elsewhere.  But even US based people have issues with access to NIH (rarely)).  Suspect it is jitter / latency;
# especially on a wireless connections.  But not had enough data to characterize it yet.
echo
echo ------------------------------------------------------------------------------------------------
echo Reference Genome Library
echo ------------------------------------------------------------------------------------------------
PS3='Choose which Reference Genome(s) you wish to download and process now: '
option=("All" "None" "Four 1K (EBI)" "hs37d5 (Dante)" "hs38 (Nebula)" "hs38DH (aDNA)" "hg19_ucsc (Yoruba)" "hg19_yseq (rCRS)" "hg38" "GRCh37 (Ensembl)" "GRCh38 (Ensembl)" "human_g1k_v37" "hs37d5 (EBI)" "hs38 (EBI)" "hs38DH (EBI)" "human_g1k_v37 (EBI)" "hg19_wgse")
select rg in "${option[@]}"; do
  # All (1), None (2) and 4xEBI (3) cause script to end; others continue option to specify other options
  case $rg in
    "All")
      echo "You can safely start the WGS Extract program while the Reference Library is being processed."
      # When selecting All, we will only try to download files that do not already exist
      bash get_reference_genomes.sh       # Download any missing reference genomes from their source
      bash process_reference_genomes.sh . # Fix compression and create indices and support files for each genome
      break
      ;;
    "None")
      echo "OK. You can always run the Upgrade / Install / Get Reference Genomes script later to process the reference genomes."
      echo ""
      break
      ;;
    "Four 1K (EBI)")
      echo "Downloading the 1K Genome models (hsXX, human_g1k_v37)) from the EBI UK server."
      echo "Downloading hs37d5 (EBI server)"
      [ -f hs37d5.fa.gz ] && rm -f hs37d5.fa.gz
      curl -kLC - --retry 5 -o hs37d5.fa.gz ftp://ftp.1000genomes.ebi.ac.uk/vol1/ftp/technical/reference/phase2_reference_assembly_sequence/hs37d5.fa.gz
      echo "Downloading hs38 (from Google Drive; EBI copy does not exist)"
      [ -f hs38.fa.gz ] && rm -f hs38.fa.gz
      get_googledrive_large_file "18EMgFMUc2pXg_thHnoobmhgXRWIQzw2S" "hs38.fa.gz"
      echo "Downloading hs38DH (EBI server, uncompressed original)"
      [ -f hs38DH.fa.gz ] && rm -f hs38DH.fa.gz
      [ -f hs38DH.fa ] && rm -f hs38DH.fa
      curl -kLC - --retry 5 -o hs38DH.fa ftp://ftp.1000genomes.ebi.ac.uk/vol1/ftp/technical/reference/GRCh38_reference_genome/GRCh38_full_analysis_set_plus_decoy_hla.fa
      echo "Downloading human_g1k_v37 (EBI server)"
      [ -f human_g1k_v37.fasta.gz ] && rm -f human_g1k_v37.fasta.gz
      curl -kLC - --retry 5 -o human_g1k_v37.fasta.gz ftp://ftp.1000genomes.ebi.ac.uk/vol1/ftp/technical/reference/human_g1k_v37.fasta.gz
      bash process_reference_genomes.sh hs37d5.fa.gz hs38.fa.gz hs38DH.fa human_g1k_v37.fasta.gz
      break
      ;;
    "hs37d5 (Dante)")
      echo "Downloading and Processing hs37d5 (default NIH server)"
      [ -f hs37d5.fa.gz ] && rm -f hs37d5.fa.gz
      curl -kLC - --retry 5 -o hs37d5.fa.gz ftp://ftp-trace.ncbi.nih.gov/1000genomes/ftp/technical/reference/phase2_reference_assembly_sequence/hs37d5.fa.gz
      [ -f hs37d5.fa.gz ] && bash process_reference_genomes.sh hs37d5.fa.gz
      ;;
    "hs37d5 (EBI)")
      echo "Downloading and Processing hs37d5 (EBI server)"
      [ -f hs37d5.fa.gz ] && rm -f hs37d5.fa.gz
      curl -kLC - --retry 5 -o hs37d5.fa.gz ftp://ftp.1000genomes.ebi.ac.uk/vol1/ftp/technical/reference/phase2_reference_assembly_sequence/hs37d5.fa.gz
      [ -f hs37d5.fa.gz ] && bash process_reference_genomes.sh hs37d5.fa.gz
      ;;
    "hs38 (Nebula)")
      echo "Downloading and Processing hs38 (default NIH server)"
      [ -f hs38.fa.gz ] && rm -f hs38.fa.gz
      curl -kLC - --retry 5 -o hs38.fa.gz ftp://ftp.ncbi.nlm.nih.gov/genomes/archive/old_genbank/Eukaryotes/vertebrates_mammals/Homo_sapiens/GRCh38/seqs_for_alignment_pipelines/GCA_000001405.15_GRCh38_no_alt_analysis_set.fna.gz
      [ -f hs38.fa.gz ] && bash process_reference_genomes.sh hs38.fa.gz
      ;;
    "hs38 (EBI)")
      echo "Downloading and Processing hs38 (Google Drive backup; EBI does not exist)"
      [ -f hs38.fa.gz ] && rm -f hs38.fa.gz
      get_googledrive_large_file "18EMgFMUc2pXg_thHnoobmhgXRWIQzw2S" "hs38.fa.gz"
      # curl -kLC - --retry 5 -o hg19_wgse.fa.gz 'https://api.onedrive.com/v1.0/shares/s!AgorjTSMFYpjde1tXQ1bDvCrlFo/root/content'
      [ -f hs38.fa.gz ] && bash process_reference_genomes.sh hs38.fa.gz
      ;;
    "hs38DH (aDNA)")
      echo "Downloading and Processing hs38DH (default NIH server)"
      [ -f hs38DH.fa.gz ] && rm -f hs38DH.fa.gz
      curl -kLC - --retry 5 -o hs38DH.fa ftp://ftp-trace.ncbi.nih.gov/1000genomes/ftp/technical/reference/GRCh38_reference_genome/GRCh38_full_analysis_set_plus_decoy_hla.fa
      [ -f hs38DH.fa ] && bash process_reference_genomes.sh hs38DH.fa
      ;;
    "hs38DH (EBI)")
      echo "Downloading and Processing hs38DH (EBI server, uncompressed original)"
      [ -f hs38DH.fa.gz ] && rm -f hs38DH.fa.gz
      [ -f hs38DH.fa ] && rm -f hs38DH.fa
      curl -kLC - --retry 5 -o hs38DH.fa ftp://ftp.1000genomes.ebi.ac.uk/vol1/ftp/technical/reference/GRCh38_reference_genome/GRCh38_full_analysis_set_plus_decoy_hla.fa
      [ -f hs38DH.fa ] && bash process_reference_genomes.sh hs38DH.fa
      ;;
    "hg19_ucsc (Yoruba)")
      echo "Downloading and Processing hg19 (Yoruba, UCSC)"
      [ -f hg19.fa.gz ] && rm -f hg19.fa.gz
      curl -kLC - --retry 5 -o hg19.fa.gz ftp://hgdownload.soe.ucsc.edu/goldenPath/hg19/bigZips/hg19.fa.gz
      [ -f hg19.fa.gz ] && bash process_reference_genomes.sh hg19.fa.gz
      ;;
    "hg19_yseq (rCRS)")
      echo "Downloading and Processing hg19_yseq (rCRS model)"
      [ -f hg19_yseq.fa.gz ] && rm -f hg19_yseq.fa.gz     # Post-processed version
      [ -f hg19_yseq.fa.zip ] && rm -f hg19_yseq.fa.zip   # Downloaded version, before processing
      curl -kLC - --retry 5 -o hg19_yseq.fa.zip http://genomes.yseq.net/WGS/ref/hg19/hg19.zip
      [ -f hg19_yseq.fa.zip ] && bash process_reference_genomes.sh hg19_yseq.fa.zip
      ;;
    "hg38")
      echo "Downloading and Processing hg38 (UCSC)"
      [ -f hg38.fa.gz ] && rm -f hg38.fa.gz
      curl -kLC - --retry 5 -o hg38.fa.gz ftp://hgdownload.soe.ucsc.edu/goldenPath/hg38/bigZips/hg38.fa.gz
      [ -f hg38.fa.gz ] && bash process_reference_genomes.sh hg38.fa.gz
      ;;
    "GRCh37 (Ensembl)")
      echo "Downloading and Processing Homo_sapiens.GRCh37 (EBI Ensembl)"
      [ -f Homo_sapiens.GRCh37.dna.toplevel.fa.gz ] && rm -f Homo_sapiens.GRCh37.dna.toplevel.fa.gz
      curl -kLC - --retry 5 -o Homo_sapiens.GRCh37.dna.toplevel.fa.gz ftp://ftp.ensembl.org/pub/release-75/fasta/homo_sapiens/dna/Homo_sapiens.GRCh37.75.dna.toplevel.fa.gz
      [ -f Homo_sapiens.GRCh37.dna.toplevel.fa.gz ] && bash process_reference_genomes.sh Homo_sapiens.GRCh37.dna.toplevel.fa.gz
      ;;
    "GRCh38 (Ensembl)")
      echo "Downloading and Processing Homo_sapiens.GRCh38 (EBI Ensembl)"
      [ -f Homo_sapiens.GRCh38.dna.toplevel.fa.gz ] && rm -f Homo_sapiens.GRCh38.dna.toplevel.fa.gz
      curl -kLC - --retry 5 -o Homo_sapiens.GRCh38.dna.toplevel.fa.gz ftp://ftp.ensembl.org/pub/release-102/fasta/homo_sapiens/dna_index/Homo_sapiens.GRCh38.dna.toplevel.fa.gz
      [ -f Homo_sapiens.GRCh38.dna.toplevel.fa.gz ] && bash process_reference_genomes.sh Homo_sapiens.GRCh38.dna.toplevel.fa.gz
      ;;
    "human_g1k_v37")
      echo "Downloading and Processing human_g1k_v37"
      [ -f human_g1k_v37.fasta.gz ] && rm -f human_g1k_v37.fasta.gz
      curl -kLC - --retry 5 -o human_g1k_v37.fasta.gz ftp://ftp-trace.ncbi.nih.gov/1000genomes/ftp/technical/reference/human_g1k_v37.fasta.gz
      [ -f human_g1k_v37.fasta.gz ] && bash process_reference_genomes.sh human_g1k_v37.fasta.gz
      ;;
    "human_g1k_v37 (EBI)")
      echo "Downloading and Processing human_g1k_v37 (EBI server)"
      [ -f human_g1k_v37.fasta.gz ] && rm -f human_g1k_v37.fasta.gz
      curl -kLC - --retry 5 -o human_g1k_v37.fasta.gz ftp://ftp.1000genomes.ebi.ac.uk/vol1/ftp/technical/reference/human_g1k_v37.fasta.gz
      [ -f human_g1k_v37.fasta.gz ] && bash process_reference_genomes.sh human_g1k_v37.fasta.gz
      ;;
    "hg19_wgse")
      echo "Downloading and Processing hg19_wgse (custom)"
      [ -f hg19_wgse.fa.gz ] && rm -f hg19_wgse.fa.gz
      # get_googledrive_large_file "1O-Kb8dpG3wccfbPeClBg0oM33eT7UwYd" "hg19_wgse.fa.gz"
      curl -kLC - --retry 5 -o hg19_wgse.fa.gz 'https://api.onedrive.com/v1.0/shares/s!AgorjTSMFYpjde1tXQ1bDvCrlFo/root/content'
      [ -f hg19_wgse.fa.gz ] && bash process_reference_genomes.sh hg19_wgse.fa.gz
      ;;
    *)
      echo "Please enter a valid option (emter 2 to exit without doing anything)"
      ;;
  esac
done
echo "Finished installing and processing Reference Genomes."
