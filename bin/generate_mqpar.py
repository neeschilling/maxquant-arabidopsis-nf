#!/usr/bin/env python3

import argparse
import shutil
import xml.etree.ElementTree as ET
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(
        description="Generate a MaxQuant mqpar.xml for a Nextflow experiment."
    )
    parser.add_argument("--template", required=True)
    parser.add_argument("--fasta", required=True)
    parser.add_argument("--raw", nargs="+", required=True)
    parser.add_argument("--experiment", nargs="+", required=True)
    parser.add_argument("--output", default="mqpar.xml")

    args = parser.parse_args()

    template = Path(args.template)
    fasta = Path(args.fasta)
    raw_files = [Path(p) for p in args.raw]
    experiments = args.experiment

    if len(raw_files) != len(experiments):
        parser.error("The number of RAW files must match the number of experiments.")

    for path in [template, fasta, *raw_files]:
        if not path.is_file():
            parser.error(f"Input file does not exist: {path}")

    # Prepare a directory containing all files needed by MaxQuant.
    input_dir = Path("prepared_inputs")
    input_dir.mkdir(exist_ok=True)

    fasta_name = "reference.fasta"
    shutil.copy2(fasta, input_dir / fasta_name)

    staged_raw_names = []

    for raw in raw_files:
        destination = input_dir / raw.name

        if destination.exists():
            parser.error(f"Duplicate RAW filename: {raw.name}")

        shutil.copy2(raw, destination)
        staged_raw_names.append(raw.name)

    # Read the template XML.
    tree = ET.parse(template)
    root = tree.getroot()

    # Update FASTA path.
    fasta_path = root.find(".//fastaFilePath")
    if fasta_path is None:
        parser.error("Could not find <fastaFilePath> in the XML template.")

    fasta_path.text = f"PLACEHOLDER/prepared_inputs/{fasta_name}"

    # Update RAW file paths.
    file_paths = root.find(".//filePaths")
    if file_paths is None:
        parser.error("Could not find <filePaths> in the XML template.")

    file_paths[:] = [
        ET.Element("string", {}) for _ in staged_raw_names
    ]

    for element, raw_name in zip(file_paths, staged_raw_names):
        element.text = f"PLACEHOLDER/prepared_inputs/{raw_name}"

    # Update experiment names.
    experiment_paths = root.find(".//experiments")
    if experiment_paths is None:
        parser.error("Could not find <experiments> in the XML template.")

    experiment_paths[:] = [
        ET.Element("string", {}) for _ in experiments
    ]

    for element, experiment in zip(experiment_paths, experiments):
        element.text = experiment

    # Keep all RAW-dependent lists aligned.
    resize_xml_list(root, "fractions", len(raw_files))
    resize_xml_list(root, "ptms", len(raw_files))
    resize_xml_list(root, "paramGroupIndices", len(raw_files))
    resize_xml_list(root, "referenceChannel", len(raw_files))

    # Write the generated XML.
    tree.write(args.output, encoding="utf-8", xml_declaration=True)

    print(f"Generated {args.output}")
    print(f"FASTA: {fasta}")
    print(f"RAW files: {len(raw_files)}")

def resize_xml_list(root, tag, count):
    """Resize a repeated XML element list to match the number of RAW files."""
    element = root.find(f".//{tag}")

    if element is None:
        raise ValueError(f"Could not find XML element: {tag}")

    if len(element) == 0:
        raise ValueError(f"No template entries found in {tag}")

    template_child = element[0]
    child_tag = template_child.tag
    default_value = template_child.text

    element.clear()

    for _ in range(count):
        child = ET.SubElement(element, child_tag)
        child.text = default_value

if __name__ == "__main__":
    main()