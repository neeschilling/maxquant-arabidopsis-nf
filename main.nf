#!/usr/bin/env nextflow


params {
    // General parameters
    datadir: Path = "${launchDir}/data/raw"
    outdir: String = "${launchDir}/results"

    // Input parameters
    samplesheet: Path = "${launchDir}/assets/test_samplesheet.csv"
    reference_peptides: Path = "${launchDir}/data/reference/TAIR10_pep_20101214.fasta"
    mqpar_template: Path = "${launchDir}/data/reference/mqpar_template.xml"


    // Maxquant
    maxquant_cpus: Integer = 10

    // Star
    
}

include { MAXQUANT_LFQ as maxquant } from "./modules/maxquant" 
include { GENERATE_MQPAR as mqpar } from './modules/mqpar'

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
            tuple(
                row.sample,
                file(row.raw_file, checkIfExists: true)
            )
        }

    


    all_samples_ch = samples_ch.toList()

    mqpar_input_ch = all_samples_ch.map { entries ->

    def experiments = entries.collect { sample -> sample[0] }
    def raw_files = entries.collect { sample -> sample[1] }

        tuple(
            [id: 'arabidopsis_experiment'],
            file(params.mqpar_template, checkIfExists: true),
            file(params.reference_peptides, checkIfExists: true),
            raw_files,
            experiments
        )
    }

// Generate XML and stage all required input files
mqpar(mqpar_input_ch)

mqpar_input_ch.view { meta, template, fasta, raw_files, experiments ->
    """
    META: ${meta}
    TEMPLATE: ${template}
    FASTA: ${fasta}
    RAW FILES: ${raw_files}
    EXPERIMENTS: ${experiments}
    RAW FILE TYPES: ${raw_files.collect { it.getClass().getName() }}
    """.stripIndent()
}

maxquant(mqpar.out.prepared)
}