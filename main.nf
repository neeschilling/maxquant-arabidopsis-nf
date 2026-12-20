#!/usr/bin/env nextflow


params {
    // General parameters
    datadir: Path = "${launchDir}/data/raw"
    outdir: String = "${launchDir}/results"

    // Input parameters
    samplesheet: Path = "${launchDir}/assets/test_samplesheet.csv"
    reference_petides: Path = "${launchDir}/data/reference/TAIR10_pep_20101214.fasta"


    // Maxquant
    maxquant_cpus: Integer = 10

    // Star
    
}

include { maxquant_test } from "./modules/maxquant_test" 

// Running a workflow with the defined processes here.  
workflow {
    log.info """\
        LIST OF PARAMETERS
    ================================
                GENERAL
    Data-folder      : ${params.datadir}
    Results-folder   : ${params.outdir}
    ================================
        INPUT & REFERENCES 
    Samplesheet      : ${params.samplesheet}
    Reference Peptides : ${params.reference_peptides}

    ================================
            Maxquant
    CPUs   : ${params.maxquant_cpus}

    ================================
    """
    // Create channels for raw peptide files 
    def samples_ch = Channel
        .fromPath( params.samplesheet, checkIfExists: true )
        .splitCsv(header:true)
        .map{ row -> 
            def raw_file = file(row.raw_file, checkIfExists: true)
            tuple( row.sample, raw_file ) 
        }

    samples_ch.view { sample, raw_file ->
    "Preparing sample: ${sample} | RAW file: ${raw_file}"
}

    maxquant_test(samples_ch)
}