WGS Extract Beta v3

Congratulations on downloading the WGS Extract v3 Program and Installer.

IMPORTANT NOTE: Apple MacOS users, the first time you run any of these script files, CTRL-Click and select Open.
  Then select Open on the pop-up dialog to approve the script for for future "click to start". In the future,
  simply click the icon to start the script.

On all platforms, starting the script from a Terminal / cmd.exe shell can assure you see any errors that may occur.
On Win10/11, you "call" a .bat file.  In all others, simply type "bash -x" and then give the script name.

Click on the appropriate installer for your computer:
    Microsoft Win10/11      Install_Win10.bat
    Apple MacOSX, BigSur    Install_MacOS.command       (CTRL-Click the first time)
    Ubuntu Linux (LTS)      Install_UbuntuLinux.sh

OR place these Installer files in your old Beta v2 or v3 release directory and

Click on the Upgrader for your computer:
    Microsoft Win10/11      Upgrade_Win10.bat
    Apple MacOSX, BigSur    Upgrade_MacOS.command       (Ctrl-Click and Open the first time)
    Ubuntu Linux (LTS)      Upgrade_UbuntuLinux.sh      (actually a universal upgrader for all platforms)

Installers / Upgrade tools are re-entrant. They will update tools and libraries (except WGS Extract) if run again.
To force WGS Extract v3 to update, delete its "program/" directory tree before running the upgrader script.

You can answer "No (2)" to the Reference Genome library build question at the end.  Just plan to then run the
Upgrader at a later time to finish that task. Program installation is only 10-15 minutes whereas the Reference Genome
Library may take 30 minutes to 6 hours to download and setup; depending on your internet connection speed and
your computer horsepower. The libraries are not needed to start the program and do basic tasks on BAM files. Even
if you answer "Yes (1)", you can start WGS Extract program while the Reference Library work continues.

Start the program by clicking on the Start script for your computer:
    Microsoft Win10/11      Start_Win10.bat
    Apple MacOSX, BigSur    Start_MacOS.command         (CTRL-Click and Open the first time)
    Ubuntu Linux (LTS)      Start_UbuntuLinux.sh

Make an alias / shortcut of the Start script file, name it WGSExtract, and put it wherever convenient (desktop,
Application folder, Start menu, etc). How you do this is different for each OS. Search the internet to learn more.

If you have troubles with the install of some of the Reference Genome Library, or only wish to download and install each
specific reference genome as and when needed, then you can use individual reference genome install scripts in the
reference/genomes/ folder.  There are also four scripts labeled _EBI as alternates for the predefined ones of a similar
name.  For when you are having trouble downloading from the NIH servers in the primary scripts.  Try those scripts if
the main ones fail on the 1K Genome project files found at NIH. Each reference genome is about one gigabyte in size and
only needed for specific commands when using BAMs that reference them. Often, you may only need one or two of the
reference genome files. See the manual for more information.

See the Installation chapter in the Beta v3 Users Manual for more details: https://bit.ly/35IziTY

Full source code and documentation at https://wgsextract.github.io/