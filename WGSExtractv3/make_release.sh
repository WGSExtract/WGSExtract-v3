#!/bin/bash -x
# WGS Extract Make Release ZIPs Script
# Copyright (C) 2021 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.
#

release=WGSExtractv3			# Release directory in .zip
version=-Betav3_10Jul2021		# Version in file name for release (does not change settings.py version setting)

# Specifically to be run on MacOS to get permissions setup correctly when unzip'ed on Unix platforms
case $OSTYPE in
darwin*) ;;     # Ignore / OK if MacOS
*)
  echo "*** Error: Must be run from MacOS to get permissions and filetype in .zip set correctly"
  exit 1
  ;;
esac

# Need to make sure WGSExtractv3 directory does not exist; will not delete in case important
if [ -f ../WGSExtractv3 ]; then
  echo WGSExtractv3 directory already exists and may not be empty
  exit 1
fi

# We are trying to create two .zip files.  One of just the Installers.  And one of a clean release of source files,
# various reference templates, and the like.  Have to be careful as development directory has lots of links out to
# other areas. So explicitly list every file to grab. But, how to get files and directories ...

# Assure correct permissions for key files
chmod 0755 *.bat *.command *.sh reference/genomes/*.sh
chmod 0644 *.txt

# Use BOM tools to create a list of files we want.  Instead of making a list of files we want, we create a list of
# everything in the development directory and remove what we know we don't want.  Must be careful as could snare
# unintended temporary or not-ready-for-release new files.  Therefore assumes a clean development directory.
# grep -v gets rid of files and directories equally well.
# using -s Dev gives Input/output error if mounted volume in vmware
mkbom -s . dev.bom
lsbom dev.bom | grep -v "./jre" | grep -v "./python" | grep -v "./win10tools" | grep -v "./dev.bom" \
  | grep -v "./jartools/FastQC" | grep -v "./jartools/gatk-package" | grep -v "./jartools/haplogrep-2" \
  | grep -v "./reference/genomes/Homo_sapiens" | grep -v "./reference/genomes/WGSE" \
  | grep -v "./reference/genomes/hg" | grep -v "./reference/genomes/hs" | grep -v "./reference/genomes/human_g1k" \
  | grep -v ".idea" | grep -v "__pycache__" | grep -v "./temp/" | grep -v "./WGSExtract" > dev_full.lst
# Strip out content of temp/ but leave temp/; Strip out reference genomes;
# Strip out Win10 releases (jre, win10tools, python)

mkbom -s -i dev_full.lst dev_full.bom

lsbom dev_full.bom | grep -v "./jartools" | grep -v "./open_source_licenses" | grep -v "./program" \
  | grep -v "./reference" | grep -v "./temp" | grep -v "./yleaf" | grep -v "Start_" > dev_install.lst
# Remove all but the Installers, Upgrade scripts and Uninstall; readme and release notes as well

mkbom -s -i dev_install.lst dev_install.bom

rm dev.bom dev_full.lst dev_install.lst

# mv dev*bom ..  ;  cd ..

ditto -c -k --bom dev_full.bom . WGSExtract_full.zip   		# Create .zip from our release bom from inside dev
ditto -x -k WGSExtract_full.zip $release                	# Unzip into WGSExtractv3 directory
ditto -c -k --keepParent --norsrc $release WGSExtract"$version"_Full.zip  # Create new zip from WGSExtractv3
rm -rf $release WGSExtract_full.zip dev_full.bom
md5 WGSExtract"$version"_Full.zip
shasum -a 256 WGSExtract"$version"_Full.zip
du -s WGSExtract"$version"_Full.zip

ditto -c -k --bom dev_install.bom . WGSExtract_install.zip	# Create .zip from our release bom
ditto -x -k WGSExtract_install.zip $release             	# Unzip into WGSExtractv3 directory
ditto -c -k --keepParent --norsrc $release WGSExtract"$version"_installer.zip  # Create new zip from WGSExtractv3
rm -rf $release WGSExtract_install.zip dev_install.bom
md5 WGSExtract"$version"_installer.zip
shasum -a 256 WGSExtract"$version"_installer.zip
du -s WGSExtract"$version"_installer.zip

echo WGSExtractv3 Full Release and Installer .zip files created.
echo Do not forget to run:
echo   cygwin64/make_standalone.sh to get Win10tools and more for Win10 release
echo   regression/run_tests.sh to run regression tests to verify the I/O of the program transformations
