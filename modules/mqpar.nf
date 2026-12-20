process GENERATE_MQPAR {

    tag "${meta.id}"

    input:
    tuple val(meta),
          path(template),
          path(fasta),
          path(raw_files, stageAs: 'raw/*'),
          val(experiments)

    output:
    tuple val(meta),
          path("mqpar.xml"),
          path("prepared_inputs"),
          emit: prepared

    script:
    def raw_args = raw_files.collect {
        "--raw '${it}'"
    }.join(' ')

    def experiment_args = experiments.collect {
        "--experiment '${it}'"
    }.join(' ')

    """
    python ${projectDir}/bin/generate_mqpar.py \
        --template ${template} \
        --fasta ${fasta} \
        ${raw_args} \
        ${experiment_args} \
        --output mqpar.xml
    """
}