#!/bin/bash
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
  echo "*** ERROR: This is the Start script for Ubuntu Linux only."
  exit 1
  ;;
*)
  echo "*** Error: unknown OSTYPE of $OSTYPE"
  exit 1
  ;;
esac
echo "Starting WGSExtract..."
python3 ./program/wgsextract.py
read -n1 -r -p 'Press any key to close this window (first scroll up to review if desired) ...'
