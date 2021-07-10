#!/bin/bash
# WGS Extract in-place Upgrade Script (all platforms; even though labeled Ubuntu Linux)
# Copyright (C) 2021 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.
#

# Do any v3 and OS specific environment installs as part of the upgrade
# Grab the main release if only install scripts delivered so far.
# Try to reuse v2 Blobs to avoid downloading again; mostly the reference_genomes directory
# Will delete old v2 release stuff once finished grabbing what we can (if it exists)
# Will fill in any missing reference genomes

# In case called directly, get path to wintools setup first.  The Win10 Update script calls the Install_Win10 which
#  does the initial win10tools grab of the cygwin environment (small enough for Win10 to grab)
case $OSTYPE in
darwin*) ;;
linux*)
  # If not in a Terminal, start one so questions can be answered. Unfortunately Ubunutu window managers do not allow
  # you to set the terminal as the default way to open a shell script.
  # Hints at https://unix.stackexchange.com/questions/233206/ , https://askubuntu.com/questions/72549/ ,
  #  https://askubuntu.com/questions/46627/
  if [ ! -t 1 ]; then
    # Determine how to start a terminal based on Window Manager
    if [ "$XDG_CURRENT_DESKTOP" = '' ]
    then
      desktop=$(echo "$XDG_DATA_DIRS" | sed 's/.*\(xfce\|kde\|gnome\).*/\1/')
    else
      desktop=$XDG_CURRENT_DESKTOP
    fi
    desktop=${desktop,,}  # convert to lower case
    if [[ ${0::1} == "/" ]] ; then cmd="$0" ; else cmd="./$0" ; fi
    case $desktop in
    ubuntu*|gnome*)
      gnome-terminal -- "$cmd" ;;
    xfce*)
      xfce4-terminal -e "$cmd" ;;
    kde*)
      konsole "$cmd" ;;
    *)
      x-terminal-emulator -e "$cmd" ;;
    esac
    exit 0
  fi
  ;;
msys* | cygwin*)
  if [ ! -d win10tools/ ]; then
    # We are hosed as somehow this script has been called directly and not from the installation directory
    # We have no access to echo, printf or any error reporting function; but we try anyway just in case
    echo "*** ERROR: Cannot find the Windows 10 Cygwin64 tools directory previously installed."
    exit 1
  fi
  ;;
*)
  echo "*** Error: unknown OSTYPE of $OSTYPE"
  exit 1
  ;;
esac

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

# Need to find the installation as CWD could be anywhere if this script called from within GUI (in MacOS)
WGSEDIR=$(dirname "$0") # Get the directory path of this script
WGSEABS=$(
  cd "$WGSEDIR" || echo "***Internal ERROR: cd $WGSEABS"
  pwd
) # Extra to get through any symlinks, aliases, etc
WGSEESC=${WGSEABS/ /\\} # Escape embedded spaces
cd "$WGSEESC" || echo "***Internal ERROR: cd $WGSEESC"

# Do OS Specific Upgrades / additions for v2 to v3 (new environment changes)
case "$OSTYPE" in
darwin*)
  echo "*** OSX Specific Upgrades"
  LOCALPORT=/opt/local/bin/port
  if [ ! -f /opt/local/bin/7z ]; then
    sudo -H $LOCALPORT -N install p7zip md5sha1sum # Curl, bunzip2 is already in MacOS basic package
  fi
  sudo -H $LOCALPORT upgrade outdated

  # BWA is not in MacPorts! So grab a compiled version from github user smikkelsendk and put in macports bin
  # BWA is on homebrew if we decide to switch
  if [ ! -f /opt/local/bin/bwa ]; then
    arch=$(uname -m)
    case "$arch" in
    x86_64*) # For old Intel processors historically out there
      curl -kLC - --retry 5 -o bwa https://raw.githubusercontent.com/smikkelsendk/bwa-for-arm/master/bin/bwa0717-mac-x64
      sudo mv -f bwa /opt/local/bin/bwa
      ;;
    arm*) # For new M1 processor we start to encounter
      curl -kLC - --retry 5 -o bwa https://raw.githubusercontent.com/smikkelsendk/bwa-for-arm/master/bin/bwa0717-mac-arm64
      sudo mv -f bwa /opt/local/bin/bwa
      ;;
    *) echo "*** Error: Unknown MacOS architecture $arch" ;;
    esac
  fi
  # Todo minimap2 install; not in Macports nor Homebrew. Only Linux release on github master for tool

  # Make sure all libraries needed are there; not sure which were added from v2 (sudo -H not needed)
  /usr/local/bin/python3 -m pip install --upgrade pip --no-warn-script-location
  /usr/local/bin/python3 -m pip install Pillow pyliftover pyscreenshot openpyxl pandas psutil
  PATH="/opt/local/bin:$PATH"
  ;;

linux*)
  echo "*** LINUX Specific Upgrades"
  # todo check if already installed before requesting reinstall
  sudo apt-get install bwa curl p7zip-full minimap2
  pip3 install --upgrade pip --no-warn-script-location
  pip3 install pyliftover Pillow pyscreenshot openpyxl pandas psutil --no-warn-script-location --disable-pip-version-check
  ;;

msys* | cygwin*)
  echo "*** WINDOWS Specific Upgrades / Installs"

  # We check to see if Java command is already available; or if we have locally installed it already
  # Not part of v2 release nor install check; so added to update here
  if ! (command -v java &>/dev/null || [ -f jre/bin/java.exe ]); then
    echo Installing Java JRE
    # We do not need standalone Java release but easier to setup that way in batch mode
    openjdk="https://github.com/AdoptOpenJDK/openjdk11-binaries/releases/download/jdk-11.0.10%2B9/"
    curl -kLC - --retry 5 -o jre.zip $openjdk/OpenJDK11U-jre_x64_windows_hotspot_11.0.10_9.zip
    powershell Expand-Archive -LiteralPath "jre.zip" -DestinationPath "." -Force && rm -f jre.zip
    mv jdk-11.0.10+9-jre jre
    chmod a+x jre/bin/*.exe jre/bin/*.dll
    # Program does two similar checks; either simply available or if Win10, in the jre subdirectory
    echo finished installing Java JRE
  fi

  # WinPython standalone Python release
  # Was simply redistributed in v2 to everyone; now only install with Win10 users from network release
  if [ ! -d python ]; then
    echo Installing Python 3.8.9 ...
    curl -kLC - --retry 5 -o Winpython64-3.8.9.0dot.exe https://github.com/winpython/winpython/releases/download/4.1.20210417/Winpython64-3.8.9.0dot.exe
    chmod a+x Winpython64-3.8.9.0dot.exe
    ./Winpython64-3.8.9.0dot.exe -y && rm -f Winpython64-3.8.9.0dot.exe    # 7Zip self-extracting archive
    # Only need the Python interpreter; not all the IDE that comes with it
    cd WPy64-3890  &&  mv python-3.8.9.amd64 python  &&  mv python ..  &&  cd ..  &&  rm -rf WPy64-3890
    echo ... finished installing Python 3.8.9
  fi
  ( cd python         # Setup Python with the libraries we need
    echo Installing and Upgrading Python libraries ...
    ./python.exe -m pip install --upgrade pip --no-warn-script-location
    ./python.exe -m pip install pillow pyliftover pyscreenshot openpyxl pandas psutil --no-warn-script-location
    # bio (brings biopython, numpy, requests urllib3), pyfaidx, pysocks
    echo ... finished upgrading Python 3.8.9 libraries
  )

  # Grab our own bioinformatics v1.12 release to add to the existing cygwin64 Unix tools already installed
  # Was simply redestributed in v2 to everyone; now only install with Win10 users
  if [ ! -f win10tools/bin/samtools.exe ]; then # Bioinformatics tools (made with CygWin64; merge with Cygwin64)
    echo Installing Bioinformatics tools -- cygwin64 port for Win10
    # Actual file name is win10tools-bioinfo1.12.zip
    # get_googledrive_large_file "1qlBWByCnTKTyeJa3xzeI2qgnyAEDK5BR" "win10tools.zip"
    # Google decided this zip file, of the many we have, was worthy of 4 level "are your sure" check. So we
    #  encrypted it to bypass their virus check.  Need 7z to unencrypt via command line; no others allow password
    # curl -L -o win10tools.zip 'https://api.onedrive.com/v1.0/shares/s!AgorjTSMFYpjeWbKyVRfkb1yTnI/root/content'
    # 7z x -tzip -y -pWGSEv3 win10tools.zip >/dev/null && rm -f win10tools.zip
	  curl -kLC - --retry 5 -o win10tools.zip 'https://api.onedrive.com/v1.0/shares/s!AgorjTSMFYpjeWbKyVRfkb1yTnI/root/content'
	  powershell Expand-Archive -LiteralPath "win10tools.zip" -DestinationPath "." -Force  &&  rm -f win10tools.zip
	  # As some .dll's already loaded; have to make sure no conflicts (overlap) in .dll's from earlier load
    chmod a+x win10tools/bin/*.exe win10tools/bin/*.dll
    echo finished installing Bioinformatic tools.
  fi

  # Final cleanup that is not handled by initial Cygin64 install via cmd.exe; sometimes ACLs get corrupted
  [ -d win10tools/tmp ] && rm -rf win10tools/tmp
  mkdir win10tools/tmp
  chmod a+rwx win10tools/tmp
  ;;
*)
  echo "*** Error: unknown OSTYPE of $OSTYPE"
  ;; # Don't have OS specific echo ....
esac

# =============================================================================================================
# Get the full WGS Extract v3 release; just got the Install / Update script(s) during user download before
# This is common for all users and includes python code, haplogrep in jartools, yleaf and 400 MB in templates
# Also includes new, basic reference (library) with genome model processing scripts (but no genomes)
# To upgrade a release, simply delete the program folder and it will force a new install.
if [ ! -d program ]; then
  echo Installing WGS Extract v3 program and its templates ...
  # Actual file: WGSExtract-Betav3_10Jul2021_Full.zip
  # get_googledrive_large_file "1RvAYlwM1vHv0knIfXcnm3EPOmkaeYRhJ" "WGSExtractv3.zip"
  curl -kLC - --retry 5 -o WGSExtractv3.zip 'https://api.onedrive.com/v1.0/shares/s!AgorjTSMFYpjgQX81ThI613oQre_/root/content'
  case $OSTYPE in
  msys* | cygwin*)
    powershell Expand-Archive -LiteralPath "WGSExtractv3.zip" -DestinationPath "." -Force && rm -f WGSExtractv3.zip
    ;;
  darwin* | linux*)
    # unzip -qbo WGSExtractv3.zip  &&  rm -f WGSExtractv3.zip
    7z x -tzip -y WGSExtractv3.zip >/dev/null && rm -f WGSExtractv3.zip
    ;;
  esac
  \cp -rf WGSExtractv3/* . && rm -rf WGSExtractv3
  chmod a+x *.bat *.sh *.command reference/genomes/*.sh
  echo finished installing WGS Extract v3 program and templates.
fi

# ==============================================================================================================
# Perform actual v2 to v3 transformation of any Blobs we want to transfer, recreate or download
#

# Handle removing old start / install scripts (2b release and patches)

# Avoiding compiled Applescript due to Translocation issues and Apple not allowing distribution outside signed app
[ -d Install_MacOSX.app ] && rm -rf Install_MacOSX.app
[ -d Start_MacOSX.app ] && rm -rf Start_MacOSX.app
[ -d Uninstall_MacOSX.app ] && rm -rf Uninstall_MacOSX.app

# Removed all Apple script methods to start shell files; changed .sh to .command for easy start
[ -f Install_MacOSX.scpt ] && rm -f Install_MacOSX.scpt
[ -f Start_MacOSX.scpt ] && rm -f Start_MacOSX.scpt
[ -f Uninstall_MacOSX.scpt ] && rm -f Uninstall_MacOSX.scpt

# renamed to just MacOS due to BigSur 11; renamed .sh to .command for easier click-start
[ -f Install_MacOSX.sh ] && rm -f Install_MacOSX.sh
[ -f Start_MacOSX.sh ] && rm -f Start_MacOSX.sh
[ -f Uninstall_MacOSX.sh ] && rm -f Uninstall_MacOSX.sh

# Changed all OS specific files to Start_xxxx; also renamed MacOS from .sh to .command
[ -f Windows_START.bat ] && rm -f Windows_START.bat
[ -f MacOS_START.sh ] && rm -f MacOS_START.sh
[ -f Linux_START.sh ] && rm -f Linux_START.sh

[ -f 00README.txt ] && rm -f 00README.txt     # Early v3 releases; added WGSEv3 to name now
[ -f "WGSE Betav3 Release Notes.txt" ] && rm -f "WGSE Betav3 Release Notes.txt"    # Early v3 releases; now _ for space
[ -f Upgrade_v2tov3.command ] && rm -f Upgrade_v2tov3.command     # Alpha v3 names; changed to OS name for consistency
[ -f Upgrade_v2tov3.sh ] && rm -f Upgrade_v2tov3.sh
[ -f Upgrade_v2tov3.bat ] && rm -f Upgrade_v2tov3.bat
[ -f set_WGSEpath.bat ] && rm -f set_WGSEpath.bat       # In Alpha v3 release called from Install_Win10.bat; removed
[ -f make_release.sh ] && rm -f make_release.sh         # Generally for developers only; to make .zip release files

#
# We simply bundle most of the templates and similar blobs with the new release.
# But if we wanted to transform instead of re-downloading, here is what we would do.
#

# If we wanted to reuse the microarray templates; small enough that simply included with main release
# mkdir program; mkdir program/microarray;
# cp -rf programs/Extract23/raw_file_templates program/microarray
# cp -rf programs/Extract23/All_SNPs* program/microarray
# cd program/microarray
# The GRCh38 version was missing from WGSE v2; create now
# zcat All_SNPs_hg38_ref.tab.gz | grep s/^chr// > ALL_SNPs_GRCh38_ref.tab
# bgzip -i ALL_SNPs_GRCh38_ref.tab
# Need Ploidy override file now; CombinedKit generator assumes all chromosomes are ploidy 2
# echo "* * * F 2\n* * * M 2" > ploidy.txt
# cd ../..

# If we wanted to reuse the yleaf tables, then
# mkdir yleaf
# mv programs/yleaf/Position_files yleaf
# mv programs/yleaf/Hg_Prediction_tables yleaf

# If we wanted to reuse the haplogrep JAR file, then
# mkdir jartools
# mv programs/haplogrep/haplogrep.jar jartools

# Finished with saving files from the old programs/ folder; we can now remove directory structure of v2b programs/
[ -d programs ] && rm -rf programs # Removes old Win10 binary installs as well

# Some old releases delivered corrupted ACLs for temp; so lets try to correct for that
[ -d temp ] && rm -rf temp
mkdir temp
chmod a+rwx temp

#
# In v2 to v3, change from reference_genomes folder to reference/genomes. Reference/genomes should exist already and
# contain the process_reference_genomes.sh file. That is key to creating the index files.
#

# Move v2 Reference Genomes to new v3 area (only thing saved from v2 release)
if [ -d reference_genomes ] && [ -d reference/genomes ]; then
  echo "Saving existing reference genomes from v2 release ..."
  cd reference_genomes || echo "***Internal ERROR: cd reference_genomes"
  [ -f hg38.fa.gz ] && echo Moving hg38 && mv -f hg38.fa.gz ../reference/genomes/hg38.fa.gz
  [ -f hs37d5.fa.gz ] && echo Moving hs37d5 && mv -f hs37d5.fa.gz ../reference/genomes/hs37d5.fa.gz
  [ -f GCA_000001405.15_GRCh38_no_alt_analysis_set.fna.gz ] && echo Moving hs38 && mv -f GCA_000001405.15_GRCh38_no_alt_analysis_set.fna.gz ../reference/genomes/hs38.fa.gz
  [ -f human_g1k_v37.fasta.gz ] && echo Moving human_g1k_v37 && mv -f human_g1k_v37.fasta.gz ../reference/genomes/human_g1k_v37.fasta.gz
  [ -f hg19.fa.gz ] && echo Moving hg19_wgse && mv -f hg19.fa.gz ../reference/genomes/hg19_wgse.fa.gz
  cd ..
  echo "... saved needed reference files. Removing v2 release reference genomes directory."
  rm -rf reference_genomes
fi

# ==============================================================================================================
# Download and process any missing reference genomes ; ask user first

# Download any missing reference genomes; if desired to do now
if [ -d reference/genomes ]; then
  cd reference/genomes || echo "***Internal ERROR: cd reference/genomes"
  bash get_and_process_refgenomes.sh
fi

read -n1 -r -p 'Press any key to close this window (first scroll up to review if desired) ...'