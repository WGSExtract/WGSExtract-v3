###!/usr/bin/env python					# MB Jan2020  Windows   # REH 14 Mar 2020 + Minor Refactor, restore original
# Copyright (C) 2018-2019 Diego Montiel Gonzalez
# Erasmus Medical Center
# Department of Genetic Identification
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.

# YLeaf detection of Y-Haplogroups in Human DNA

import shutil                           # REH 14Mar2020
import time
import subprocess
#import string                          # v2.1 only
#import random                          # v2.1 only
import os								# REH 14Mar2020 argparse removed
import re                               # added v2.2
import pandas as pd
import numpy as np
from argparse import ArgumentParser
#from subprocess import Popen           # v2.1 only
#import collections                     # v2.1 only
#import operator                        # v2.1 only
import gc
#import platform							# MB Jan2020  Windows

pd.options.mode.chained_assignment = None  # default='warn'

os_slash = "/"							# MB Jan2020  Windows


def get_arguments():
    parser = ArgumentParser()

    parser.add_argument("-fastq", "--fastq",
            dest="Fastq", required=False,
            help="Use raw FastQ files", metavar="PATH")

    parser.add_argument("-bam", "--bam",
            dest="Bamfile", required=False,
            help="input BAM file", metavar="PATH")

    parser.add_argument("-cram", "--cram",
            dest="Cramfile", required=False,
            help="input CRAM file", metavar="PATH")

    parser.add_argument("-f", "--fasta-ref",  dest="reference",
            help="fasta reference genome sequence ", metavar="PATH", required=False)

    parser.add_argument("-pos", "--position",  dest="position",
            help="Positions file [hg19.txt or hg38.txt]", metavar="PATH", required=True)

    parser.add_argument("-out", "--output",
            dest="Outputfile", required=True,
            help="Folder name containing outputs", metavar="STRING")

    parser.add_argument("-r", "--Reads_thresh",
            help="The minimum number of reads for each base",
            type=int, required=False,
            default=50)

    parser.add_argument("-q", "--Quality_thresh",
            help="Minimum quality for each read, integer between 10 and 39, inclusive \n [10-40]",
            type=int, required=True)

    parser.add_argument("-b", "--Base_majority",
            help="The minimum percentage of a base result for acceptance \n [50-99]",
            type=int, required=True)

    parser.add_argument("-t", "--Threads", dest="threads",
            help="Set number of additional threads to use during alignment BWA-MEM",
            type=int, default=2)

    # MB Jan2020 Added these two for portability when calling from WGS Extract (do not have its environment)
    parser.add_argument("-py", "--Python3", dest="python3", help="Path and command to invoke Python3",
            metavar="PATH", required=True)       # MB Jan2020     Windows

    parser.add_argument("-samt", "--Samtools", dest="samtools", help="Path and command to invoke samtools",
            metavar="PATH", required=True)       # MB Jan2020    Windows

    args = parser.parse_args()
    return args


def get_frequency_table(mpileup):
    bases = ["A","T","G","C","+","-"]
    frequency_table = {}

    for i in mpileup.values:
        fastadict = {"A":0,"T":0,"G":0,"C":0}
        sequence = i[9] #actual sequence
        sequence = sequence.upper()
        sequence = trimm_caret(sequence)
        sequence = sequence.replace("$", "")
        indel_pos = find_all_indels(sequence)
        ### Count number of indels
        indels = count_indels(sequence, indel_pos)
        fastadict.update(indels)
        fastadict["-"] += sequence.count("*")
        ### Trimm Indels
        trimm_sequence = trimm_indels(sequence, indel_pos)
        for seq in trimm_sequence:
            if seq in fastadict:
                fastadict[seq] +=1
        frequency_table.update({i[3]:list(fastadict.values())})
    df_frequency_table = pd.DataFrame.from_dict(frequency_table, orient='index')
    df_frequency_table.columns = bases
    return df_frequency_table


def find_all_indels(s):
    find_all = lambda c,s: [x for x in range(c.find(s), len(c)) if c[x] == s]
    list_pos = []
    for i in find_all(s,"-"):
        list_pos.append(i)
    for i in find_all(s,"+"):
        list_pos.append(i)
    return sorted(list_pos)


def count_indels(s, pos):
    dict_indel = {"+":0,"-":0}
    if pos == []:
        return dict_indel
    if len(pos) > 0:
        for i in range(0,len(pos)):
            try: # in case it is not a number but a base pair e.g. A
                dict_indel[s[pos[i]]] += int(s[pos[i]+1])
            except ValueError:
                dict_indel[s[pos[i]]] += 1
                continue
    return dict_indel


def trimm_indels(s, pos):
    ## Receives a sequence and trimms indels
    if pos == []:
        return s
    u_sequence = ""
    start =  pos[0]
    count = (start+1)
    try: # in case it is not a number but a base pair e.g. A
        end = count+int(s[count])+1
    except ValueError:
        end = start+1
    u_sequence = s[:start]
    if len(pos) > 1:
        for i in range(1,len(pos)):
            start = end
            u_sequence += s[start:pos[i]]
            start = pos[i]
            count = (start+1)
            try: # in case it is not a number but a base pair e.g. A
                end = count+int(s[count])+1
            except ValueError:
                end = start+1
            if pos[-1] == pos[i]:
                #print(s[end:])
                u_sequence += s[end:]
    else:
        u_sequence += s[end:]
    return u_sequence


def trimm_caret(s):
    find_all = lambda c,s: [x for x in range(c.find(s), len(c)) if c[x] == s]
    list_pos = []
    for i in find_all(s,"^"):
        list_pos.append(i)
    if list_pos == []:
        return s
    i = 0
    start = 0
    end = 0
    sequence = ""
    while i<len(s):
        if s[i] == "^":
            end = i
            sequence += (s[start:end])
            start = i+1
        elif i >= list_pos[-1]+1:
            sequence += (s[list_pos[-1]+1:])
            break
        i+=1
    return sequence

""" v2.1 expanded in v2.2 but not needed in WGSExtract
def execute_mpileup(header, bam_file, pileupfile, Quality_thresh, folder, reference):
    if reference:
        cmd = "samtools mpileup -f {} -AQ{} -r {} {} > {}".format(reference,
                                                                  Quality_thresh, header, bam_file, pileupfile)

    else:
        cmd = "samtools mpileup -AQ{} -r {} {} > {}".format(Quality_thresh,
                                                            header, bam_file, pileupfile)
        # print(cmd)
    subprocess.call(cmd, shell=True)
"""

def chromosome_table(path_file, path_folder, file_name):
    output = path_folder+file_name+'.chr'	# MB Jan2020 Windows
    tmp_output = path_folder+"tmp.txt"

    cmd = f'{args.samtools} idxstats "{path_file}" > "{tmp_output}"'
    run_cmd(cmd, "samtools idxstats")   # This takes a second on BAM, 15+min on a CRAM

    df_chromosome = pd.read_table(tmp_output, header=None)

    total_reads = sum(df_chromosome[2])
    df_chromosome["perc"] = (df_chromosome[2]/total_reads)*100
    df_chromosome = df_chromosome.round(decimals=2)
    df_chromosome['perc'] = df_chromosome['perc'].astype(str) + '%'
    df_chromosome = df_chromosome.drop(columns=[1, 3])
    df_chromosome.columns = ['chr', 'reads', 'perc']
    df_chromosome.to_csv(output, index=None, sep="\t")

    os.remove(tmp_output)							# MB Jan2020 Windows et al

    if 'Y' in df_chromosome["chr"].values:
        return "Y", total_reads
    elif 'chrY' in df_chromosome["chr"].values:
        return "chrY", total_reads


def check_if_folder(path,ext):
    list_files = []
    if os.path.isdir(path):
        dirpath = os.walk(path)
        for dirpath, dirnames, filenames in dirpath:
            for filename in [f for f in filenames if f.endswith(ext)]:
                files = os.path.join(dirpath, filename)
                list_files.append(files)
        return list_files
    else:
        return [path]


def get_folder_name(path_file):
    #print("pathfile: " +path_file)					# MB Jan2020 debug
    folder      = path_file.split("/")[-1]
    #print("bam file: " +folder)						# MB Jan2020 debug
    folder_name = os.path.splitext(folder)[0]
    #print("bam base name: " +folder_name)				# MB Jan2020 debug
    return folder_name


def create_tmp_dirs(folder):    # REH20Mar2020  Major cleanup / pythonize from original
    print ("Folder in create_tmp_dirs: " + folder)	# MB Jan2020 debug
    if os.path.isdir(folder):
        print("WARNING! Temporary "+folder+" already exists. Removing.")
        try:
            shutil.rmtree(folder)
        except:
            pass        # OS Exception; often because folder in use already if user left something open looking at file
        else:
            os.mkdir(folder)    # Only do mkdir() if removal was successful
    else:
        os.mkdir(folder)							# MB Jan2020 Windows
    return True


def replace_with_bases(base, read_result):      # New in v2.2
    """
    Parameters
    ----------
    base : string
        single character from the ref base ACGT.
    result : string
        line from the pileup read_result with commas and periods (,..).
    Returns
    -------
    replace commas and periods from results using the ref base
        DESCRIPTION.
    """
    if re.search("^[ACTG]", base):
        return read_result.replace(",", base[0]).replace(".", base[0])
    else:
        return read_result


def extract_haplogroups(path_Markerfile, Reads_thresh, Base_majority,
                        path_Pileupfile, log_output, fmf_output, Outputfile, flag):
    print("Extracting haplogroups...")
    Markerfile = pd.read_csv(path_Markerfile, header=None, sep="\t")
    Markerfile.columns = ["chr", "marker_name", "haplogroup", "pos", "mutation", "anc", "der"]
    Markerfile = Markerfile.drop_duplicates(subset='pos', keep='first', inplace=False)

    Pileupfile = pd.read_csv(path_Pileupfile, header=None, sep="\t", dtype = {0:str,1:int,2:str,3:int,4:str,5:str})
    Pileupfile.columns = ['chr', 'pos', 'refbase', 'reads', 'align', 'quality']

    if flag == "cram":
        ref_base = Pileupfile["refbase"].values
        read_results = Pileupfile["align"].values
        new_read_results = list(map(replace_with_bases, ref_base, read_results))
        Pileupfile["align"] = new_read_results

    log_output_list = []
    log_output_list.append("Total of reads: "+str(len(Pileupfile))) #total of reads

    intersect_pos = np.intersect1d(Pileupfile['pos'], Markerfile['pos'])
    Markerfile = Markerfile.loc[Markerfile['pos'].isin(intersect_pos)]
    Markerfile = Markerfile.sort_values(by=['pos'])
    Pileupfile = Pileupfile.loc[Pileupfile['pos'].isin(intersect_pos)]

    Pileupfile = Pileupfile.drop(['chr'], axis=1)
    df = pd.merge(Markerfile, Pileupfile, on='pos')

    MarkerfileLen = len(Markerfile)
    del [[Pileupfile,Markerfile]]
    gc.collect()
    Pileupfile=pd.DataFrame()
    Markerfile=pd.DataFrame()

    #valid markers from positionsfile.txt
    log_output_list.append("Valid markers: "+str(MarkerfileLen))

    index_belowzero = df[df["reads"] == 0].index
    df_belowzero = df[df.index.isin(index_belowzero)]
    df_belowzero = df_belowzero.drop(['refbase','align','quality'], axis=1)
    df_belowzero["called_perc"] = "NA"
    df_belowzero["called_base"] = "NA"
    df_belowzero["state"] = "NA"
    df_belowzero["Description"] = "Position with zero reads"

    df = df[~df.index.isin(index_belowzero)]

    df_freq_table = get_frequency_table(df)
    df_freq_table = df_freq_table.drop(['+','-'], axis=1)
    df = df.drop(['refbase','align','quality'], axis=1)

    list_col_indices = np.argmax(df_freq_table.values, axis=1)
    called_base = df_freq_table.columns[list_col_indices]
    total_count_bases = np.sum(df_freq_table.values, axis=1)
    max_count_bases = np.max(df_freq_table, axis=1)
    called_perc = round((max_count_bases/total_count_bases)*100,1)

    bool_anc = np.equal(np.array(called_base), df["anc"].values)
    bool_der = np.equal(np.array(called_base), df["der"].values)

    bool_list_anc = np.where(bool_anc,'A','D')
    bool_list_anc = bool_list_anc.astype('object')
    bool_list_der = np.where(bool_der,'D','A')
    bool_list_der = bool_list_der.astype('object')
    bool_list_state = np.equal(bool_list_anc, bool_list_der)

    df["called_perc"] = np.array(called_perc, dtype=int)
    df["called_base"] = called_base
    df["state"] = bool_list_anc
    df["bool_state"] = bool_list_state

    ## discordant genotypes
    df_discordantgenotype = df[~bool_list_state]
    df_discordantgenotype = df_discordantgenotype.drop(["bool_state"], axis=1)
    df_discordantgenotype["state"] = "NA"
    df_discordantgenotype["Description"] = "Discordant genotype"

    columns_fmf = df_discordantgenotype.columns
    df = df[bool_list_state]

    ## read threshold
    df_readsthreshold = df[df["reads"] < Reads_thresh]
    df_readsthreshold["Description"] = "Below read threshold"
    df = df[df["reads"] >= Reads_thresh]

    ## filter by base percentage
    df_basemajority = df[df["called_perc"] < Base_majority]
    df_basemajority["Description"] = "Below base majority"
    df = df[df["called_perc"] >= Base_majority]

    # index_to_remove = np.concatenate((df_basemajority.index,df_readsthreshold.index,
    #                                  df_discordantgenotype.index), axis=None)  # v2.1 only

    df_fmf = pd.concat([df_belowzero,df_readsthreshold, df_basemajority, df_discordantgenotype], axis=0, sort=True)
    df_fmf = df_fmf[columns_fmf]

    #df_out = df[~df.index.isin(index_to_remove)]       # v2.1 only
    df_out = df.drop(["bool_state"], axis=1)
    df_out = df_out.sort_values(by=['haplogroup'], ascending=True)

    log_output_list.append("Markers with zero reads: "+str(len(df_belowzero)))
    log_output_list.append("Markers below the read threshold {"+str(Reads_thresh)+"}: "+str(len(df_readsthreshold)))
    log_output_list.append("Markers below the base majority threshold {"+str(Base_majority)+"}: "+str(len(df_basemajority)))
    log_output_list.append("Markers with discordant genotype: "+str(len(df_discordantgenotype)))
    log_output_list.append("Markers without haplogroup information: "+str(len(df_fmf)))
    log_output_list.append("Markers with haplogroup information: "+str(len(df_out)))

    with open(log_output, "a") as log:
        for marker in log_output_list:
            log.write(marker)
            log.write("\n")

    del [[df_basemajority, df_belowzero, df_discordantgenotype, df_readsthreshold, df_freq_table, df]]
    gc.collect()
    df_basemajority=pd.DataFrame()
    df_belowzero=pd.DataFrame()
    df_discordantgenotype=pd.DataFrame()
    df_readsthreshold=pd.DataFrame()
    df_freq_table=pd.DataFrame()
    df = pd.DataFrame()

    df_out = df_out[["chr","pos","marker_name","haplogroup","mutation","anc","der","reads","called_perc","called_base","state"]]
    df_fmf.to_csv(fmf_output, sep="\t", index=False)
    df_out.to_csv(Outputfile, sep="\t", index=False)

"""  Expanded in v2.2 to handle CRAM; not used in WGS Extract version; all inline in __main__
def samtools(threads, folder, folder_name, path_file, Quality_thresh, Markerfile, reference, flag):
    file_name = folder_name
    Outputfile = folder + "/" + folder_name + ".out"
    log_output = folder + "/" + folder_name + ".log"
    fmf_output = folder + "/" + folder_name + ".fmf"
    pileupfile = folder + "/" + folder_name + ".pu"

    start_time = time.time()
    if flag == "bam":
        if not os.path.exists(path_file + '.bai'):
            cmd = "samtools index -@{} {}".format(threads, path_file)
            print(cmd)
            subprocess.call(cmd, shell=True)
    elif flag == "cram":
        if not os.path.exists(path_file + '.crai'):
            cmd = "samtools index -@{} {}".format(threads, path_file)
            print(cmd)
            subprocess.call(cmd, shell=True)

    header, total_reads = chromosome_table(path_file, folder, file_name)

    execute_mpileup(header, path_file, pileupfile, Quality_thresh, folder, reference)
    print("--- %.2f seconds in run PileUp ---" % (time.time() - start_time))

    start_time = time.time()
    extract_haplogroups(Markerfile, args.Reads_thresh, args.Base_majority,
                        pileupfile, log_output, fmf_output, Outputfile, flag)

    cmd = "rm {};".format(pileupfile)
    subprocess.call(cmd, shell=True)

    print("--- %.2f seconds in extracting haplogroups --- " % (time.time() - start_time))
    print("--- %.2f seconds to run Yleaf  ---" % (time.time() - whole_time))

    return Outputfile
"""

def logo():
    print(r"""

           |
          /|\
         /\|/\
        \\\|///
         \\|//
          |||
          |||
          |||

        """)


def run_cmd(cmd, msg, shell=True):
    """
    Added in WGS Extract version to simplify, standardize calls. Replaces samtools and mpileup routine calls
    """
    start_time = time.time()
#    if platform.system() == "Windows":
#        cmd = cmd.replace("/","\\")
    print(cmd)
    subprocess.call(cmd, shell=True)
    total_time = round(time.time()-start_time)
    print(f"--- {total_time:n} seconds to finish {msg} ---")

""" Removed from WGS Extract version as we call in __main__ directly
def predict_haplogroup(app_folder, path_file, output):
    script = app_folder + "/predict_haplogroup.py"
    cmd = "python {} -input {} -out {}".format(script, path_file, output)
    print(cmd)
    subprocess.call(cmd, shell=True)
"""

# REH 13Mar2020 Execute main code here only if run as a script; not imported
if __name__ == "__main__":

    whole_time = time.time()
    print("""\tErasmus MC Department of Genetic Identification \n\n\tYleaf: 
        software tool for human Y-chromosomal \n\tphylogenetic analysis and 
        haplogroup inference v2.2\n""")
    print("\t(updated for compatibility with WGS Extract)\n")               # REH 11 Mar2020
    logo()
    args = get_arguments()

    # REH 11 Mar2020 Added parameter checks for clarity and style; especially if run standalone
    if not (args.Fastq or args.Bamfile or args.Cramfile):                     # REH 11 Mar2020 Style
        print("--- Yleaf failed! No FASTQ or BAM file(s) specified... ---")   # REH 11 Mar2020 Style
        exit()
    elif (args.Fastq and (args.Bamfile or args.Cramfile)):
        print("--- Yleaf failed! Both FASTQ and BAM file(s) specified... ---")   # REH 11 Mar2020 Style
        exit()
    if (args.Fastq or args.Cramfile) and not args.reference:
        print("--- Yleaf failed! Missing -f reference model for FASTQ or CRAM processing... ---")   # REH 11 Mar2020 Style
        exit()

    app_folder = os.path.dirname(os.path.realpath(__file__)).replace("\\","/")  # _FP ; v2.2 changed to __name__
    app_folder += ("/" if app_folder[-1] != "/" else "")                        # Assure trailing slash

    out_file   = args.Outputfile                                                # _FN
    out_path   = os.path.split(out_file)[0]                                     # _oFP

    cwd        = os.getcwd()                                                    # _oFP
    if os.path.isabs(out_path) or cwd == os_slash:  # MB Jan2020 Windows; style
        out_folder = out_path
    else:
        out_folder = cwd + os_slash + out_path	    # MB Jan2020 Windows
    out_folder += ("/" if out_folder[-1] != "/" else "")                        # Assure trailing slash
    out_folder = out_folder.replace("\\","/")                                   # _FP

    #
    # REH 12 Mar2020  From here till end is a major refactoring / rewrite to simplify and clarify code
    #

    #print("App folder: " + app_folder)				# MB Jan2020 debug  REH10Mar2020 uncommented
    #print("Out file: " + out_file)					# MB Jan2020 debug  REH10Mar2020 uncommented
    #print("Cwd: " + cwd)							# MB Jan2020 debug  REH10Mar2020 uncommented
    #print("Out folder: " + out_folder)				# MB Jan2020 debug  REH10Mar2020 uncommented

    if not create_tmp_dirs(out_folder):             # REH 13Mar2020 Style; side-effect
        print("--- Yleaf failed! Cannot create / open Output folder... ---")
        exit()

    print("Starting Yleaf ...")                     # REH 13Mar2020 Style (moved from within conditionals)
    # REH 13Mar2020 Algorithm as written assumes all FASTQ, BAM and CRAM files in tree have different names
    # REH 13Mar2020 Algorithm as written cannot handle paired-end FASTQ files
    # REH 13Mar2020 Algorithm as originally written only allows FASTQ or BAM or CRAM processing; not mix
    # REH 13Mar2020 Does not allow .gz extension for fastq file
    if args.Fastq:
        type = "FastQ"
        files = check_if_folder(args.Fastq, '.fastq')
        flag = "fastq"
    elif args.Bamfile:
        type = "BAM"
        files = check_if_folder(args.Bamfile, '.bam')
        flag = "bam"
    else:  # Must be args.Cramfile
        type = "CRAM"
        files = check_if_folder(args.Cramfile, '.cram')
        flag = "cram"

    # Assumes all tools are in the same folder; replaces individual call routines originally in code
    samtools = args.samtools
    bcftools = args.samtools.replace("samtools", "bcftools")
    bwa      = args.samtools.replace("samtools", "bwa")

    for file in files:
        folder_name = get_folder_name (file)
        folder = os.path.join(app_folder, out_folder, folder_name, "")    # REH 11Mar2020 ugly side effect
        folder = folder.replace("\\","/")       # Force into Universal OS slash form
        if not create_tmp_dirs(folder):         # REH 11 Mar2020 ugly side effect
            print(f"--- Yleaf failed! Cannot create Output folder {folder} for {type} file: {file}. Skipping... ---")
            continue

        seq_file = file     # default if Bamfile specified; will override later if not
        ref_arg = ""        # default of no reference arg if Bamfile specified; will override later if not
        bam_file_sorted = ""    # default if Bamfile not sorted; eases test to remove later
        if args.Fastq:
            fastq_file = file
            sam_file = folder + folder_name + ".sam"       # MB Jan2020 Windows
            cmd = f'{bwa} mem -t {args.threads} {args.reference} "{fastq_file}" > "{sam_file}"'
            run_cmd(cmd, 'aligning reads to reference')     # Mimic of WGS Extract commandprocessor.py

            flag = "bam"
            bam_file = folder + folder_name + ".bam"        # MB Jan2020 Windows
            cmd = f'{samtools} view -@ {args.threads} -bS "{sam_file}" | {samtools} sort -@ {args.threads} -m 2G -o "{bam_file}"'
            run_cmd(cmd, 'converting SAM to BAM')           # Mimic of WGS Extract commandprocessor.py

            os.remove(sam_file)                         # REH 13Mar2020 Windows

            cmd = f'{samtools} index -@ {args.threads} "{bam_file}"'
            run_cmd(cmd, 'indexing BAM file')               # Mimic of WGS Extract commandprocessor.py

            bam_file_sorted = bam_file      # So we will delete later on as only a temporary file
            seq_file = bam_file
        elif args.Bamfile:
            bam_file = file
            if not os.path.exists(bam_file + '.bai'):   # REH 13Mar2020 added back in but guaranteed not needed in WGSExtract
                bam_file_sorted = folder + folder_name + ".sorted.bam"
                cmd = f'{samtools} sort -m 2G -@ {args.threads} "{bam_file}" > "{bam_file_sorted}"'
                run_cmd(cmd, 'sorting BAM file')

                cmd = f'{samtools} index -@ {args.threads} "{bam_file_sorted}"'
                run_cmd(cmd, "indexing BAM file")

                seq_file = bam_file_sorted  # Changing from file to bam_file_sorted; need to delete later on
        else:   # Only possible state left of args.Cramfile:
            cram_file = file
            if not os.path.exists(cram_file + '.crai'):
                # CRAM has to be sorted to create the CRAM; so only need to index
                cmd = f'{samtools} index -@ {args.threads} "{cram_file}"'
                run_cmd(cmd, "indexing CRAM file")

            ref_arg = f"-f {args.reference}"

        Outputfile = folder + folder_name + ".out"          # MB Jan2020 Windows
        log_output = folder + folder_name + ".log"		    # MB Jan2020 Windows
        fmf_output = folder + folder_name + ".fmf"		    # MB Jan2020 Windows
        pileupfile = folder + folder_name + ".pu" 		    # MB Jan2020 Windows

        # REH basically runs samtools idxstats; also determines chromosome naming type
        header, total_reads = chromosome_table(seq_file, folder, folder_name)

        # "samtools mpileup" will be deprecated in the future; changes to "bcftools mpileup --no-reference"
        # but "bcftools mpileup" is a formal VCF output and not a simple TSV file output
        cmd = f'{samtools} mpileup {ref_arg} -AQ{args.Quality_thresh} -r {header} "{seq_file}" > "{pileupfile}"'  # MB Jan2020
        run_cmd(cmd, 'executing Pileup')                    # Mimic of WGS Extract commandprocessor.py

        # Temporary files still left; from either Fastq or unsorted Bamfile (note: leaving index files if created)
        if os.path.exists(bam_file_sorted):
            os.remove(bam_file_sorted)
            os.remove(bam_file_sorted+".bai")

        # This is the real start of yleaf work. It starts with a pileup file and extracts variant calls itself
        # based on its own template files; could have used bcftools call (all), annotated the VCF and started with that
        # Could inline extract_haplogroup now as a single calling location here
        start_time = time.time()
        extract_haplogroups(args.position, args.Reads_thresh, args.Base_majority,
                                    pileupfile, log_output, fmf_output, Outputfile, flag)
#        os.remove(pileupfile)          # Leaving for debug purposes for now
        print("--- %.2f seconds in extracting haplogroups --- " % (time.time() - start_time) )

        # REH 13Mar2020 Ugly; need to replace with import of the module and simple call; not sub-process call
        cmd = f'{args.python3} "{app_folder}predict_haplogroup.py" -input "{out_folder}" -out "{out_file}"' # MB Jan2020 Windows
        run_cmd(cmd, "identifying haplogroup")               # Mimic of WGS Extract commandprocessor.py

    print("--- %.2f seconds to complete Yleaf  ---" % (time.time() - whole_time))
