#!/bin/bash
#
# WGS Extract Install Script for Ubuntu Linux (and similar?)
#

case $OSTYPE in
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
msys* | cygwin* | darwin*)
  echo "*** ERROR: This is the installer for Ubuntu Linux only."
  exit 1
  ;;
*)
  echo "*** Error: unknown OSTYPE of $OSTYPE"
  exit 1
  ;;
esac

clear
echo
echo "This installer has only been tested on Ubuntu. If you are using a different distribution,"
echo "then you might have to adapt this script first."
echo

echo "*** Update or add or verify some basic Unix utilities we will need."
sudo apt-get install sed coreutils zip unzip bash grep

echo "*** Install needed bioinformatics packages like samtools if missing."
sudo apt-get install samtools bcftools tabix # dos2unix  # bwa, 7z, curl handled in upgrade script below

echo "Need to make sure Python3 and its support libraries are there."
sudo apt-get install python3 python3-pip python3-tk python3-pil python3-pil.imagetk

# Now assure Java and any Java based applications (note Haplogrep and GATK are JVM based)
sudo apt-get install openjdk-11-jre  # picard-tools

echo "Testing if any Python3 modules are missing. If that's the case, they will be installed..."
# Pandas needed by yleaf
pip3 install pyliftover Pillow pyscreenshot openpyxl pandas --no-warn-script-location --disable-pip-version-check # bio
echo

echo "Handling WGS Extract specific installs via the Upgrade script"
bash Upgrade_UbuntuLinux.sh        # Handles reference genome library and BWA that is new to v3

echo ""
echo "Congratulations!  You finished installing WGS Extract v3!"
echo " You can start WGS Extract v3 by clicking the Start_UbuntuLinux.sh. Make a softlink, rename it to "
echo " WGSExtract, and place it on your desktop for convenience in starting the program."
echo ""
read -n1 -r -p 'Press any key to close this window (first scroll up to review if desired) ...'
